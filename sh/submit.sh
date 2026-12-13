#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source sh/config.sh
mode=${1:-all}
dry=${2:-}
case "$mode" in all|track|spn) ;; *) echo "Usage: bash sh/submit.sh all|track|spn [--dry-run]"; exit 2 ;; esac
[[ -z "$dry" || "$dry" == --dry-run ]] || exit 2
[[ "$mode" != spn || "$REBUILD_SST" == 0 ]] || exit 2
for flag in "$REBUILD_SST" "$REBUILD_FIELDS" "$RECLUSTER"; do [[ $flag == 0 || $flag == 1 ]] || exit 2; done

# Inputs
sst=sst_1982_2023_calendar2020.mat
mhw=MHW_noaa_1982_2023_calendar2020.mat
tr=tracks_oisst_1982_2023_calendar2020.mat
need() { [[ -r "$1" ]] || { echo "Missing $1" >&2; exit 1; }; }
if [[ -z "$dry" ]]; then
    command -v qsub >/dev/null
    command -v qrls >/dev/null
    if [[ "$mode" == spn ]]; then
        need "$SOURCE/outputs/$mhw"
        need "$SOURCE/outputs/$tr"
    else
        need "$MHW_ARCHIVE"
        need "$SST_NC"
    fi
    if [[ "$REBUILD_SST" == 1 ]]; then
        need "$OLD_SST"
        need "$NOAA20"
        need "$NOAA23"
    else
        need "$SOURCE/outputs/$sst"
    fi
    if [[ "$mode" != track ]]; then
        need "$PYTHON"
        if [[ "$REBUILD_FIELDS" == 0 ]]; then
            for y in {1982..2023}; do
                for m in 01 02 03 04 05 06 07 08 09 10 11 12; do
                    need "$PAPER/fields/era_$y$m.nc"
                    need "$PAPER/fields/mld_$y$m.nc"
                done
            done
        fi
    fi
    mkdir -p "$(dirname "$RUN")"
    mkdir "$RUN"
    cp -R code inputs sh "$RUN/"
    cd "$RUN"
    mkdir tiles annual metrics fields composites outputs logs
    for key in OLD_SST SST_NC MHW_ARCHIVE NOAA20 NOAA23 PYTHON RECLUSTER; do
        printf 'export %s=%q\n' "$key" "${!key}"
    done > run.conf
    if [[ "$REBUILD_SST" == 0 ]]; then ln -s "$SOURCE/outputs/$sst" outputs/; fi
    if [[ "$mode" == spn ]]; then ln -s "$SOURCE/outputs/$mhw" "$SOURCE/outputs/$tr" outputs/; fi
    if [[ "$REBUILD_FIELDS" == 0 ]]; then ln -s "$PAPER/fields" daily; else mkdir daily; fi
fi
echo "Run directory $RUN"

# PBS
count=0
store=scratch/v45
submit() {
    local task=$1 first=$2 last=$3 cpus=$4 mem=$5 hours=$6 dep=$7 storage=${8:-$store}
    local opts=()
    count=$((count+1))
    if [[ $count == 1 ]]; then opts+=(-h); fi
    if [[ -n "$dep" ]]; then opts+=(-W "depend=afterok:$dep"); fi
    if [[ -n "$dry" ]]; then
        jid=$count.test
    else
        jid=$(qsub -P "$PROJECT" -N "mo_$task" -o "$PWD/logs" -v "TASK=$task,FIRST=$first,LAST=$last" \
            -l "ncpus=$cpus,mem=${mem}GB,walltime=$hours,storage=$storage" "${opts[@]}" sh/run.sh)
        [[ "$jid" =~ ^[0-9]+([.][[:alnum:]_.-]+)?$ ]] || exit 1
        echo "$jid $task $first $last $dep" >> logs/jobs.txt
    fi
    echo "$jid $task $first $last $dep"
}
join_jobs() {
    local ids=("$@") tmp=() i dep
    while (( ${#ids[@]} > 12 )); do
        tmp=()
        for ((i=0;i<${#ids[@]};i+=12)); do
            dep=$(IFS=:; echo "${ids[*]:i:12}")
            submit gate 0 0 1 1 00:05:00 "$dep"
            tmp+=("$jid")
        done
        ids=("${tmp[@]}")
    done
    joined=$(IFS=:; echo "${ids[*]}")
}
submit gate 0 0 1 1 00:05:00 ""
root=$jid
parent=$root

# Detection, smoothing and tracking
if [[ "$mode" != spn ]]; then
    if [[ "$REBUILD_SST" == 1 ]]; then
        submit sst 0 0 1 6 03:00:00 "$root" "$store+gdata/ng72"
        parent=$jid
    fi
    ids=()
    for i in {1..8}; do
        submit detect "$i" "$i" 1 5 01:00:00 "$parent"
        ids+=("$jid")
    done
    join_jobs "${ids[@]}"
    submit merge 0 0 1 6 01:00:00 "$joined"
    parent=$jid
    ids=()
    for y in {1982..2023}; do
        submit smooth "$y" "$y" 1 4 00:30:00 "$parent" "$store+gdata/ng72"
        ids+=("$jid")
    done
    join_jobs "${ids[@]}"
    submit track 0 0 2 16 02:00:00 "$joined"
    parent=$jid
fi

# Fields and SPN
if [[ "$mode" != track ]]; then
    submit pixels 0 0 4 24 01:30:00 "$parent"
    pixels=$jid
    submit radius 0 0 1 4 01:00:00 "$pixels"
    radius=$jid
    fields=$pixels
    if [[ "$REBUILD_FIELDS" == 1 ]]; then
        submit build 0 0 1 2 00:15:00 "$root"
        build=$jid
        ids=("$pixels")
        for ((i=0;i<504;i+=3)); do
            submit era "$i" "$((i+2))" 1 4 04:00:00 "$build" "$store+gdata/rt52"
            ids+=("$jid")
            submit mld "$i" "$((i+2))" 1 4 03:00:00 "$root" "$store+gdata/gb6+gdata/cj50"
            ids+=("$jid")
        done
        join_jobs "${ids[@]}"
        fields=$joined
    fi
    ids=("$radius")
    for i in {1..12}; do
        submit sample "$i" "$i" 1 5 02:00:00 "$fields"
        ids+=("$jid")
    done
    join_jobs "${ids[@]}"
    submit labels 0 0 4 24 03:00:00 "$joined"
    parent=$jid
    ids=()
    for ((i=0;i<504;i+=4)); do
        submit spn "$i" "$((i+3))" 1 6 03:00:00 "$parent"
        ids+=("$jid")
    done
    join_jobs "${ids[@]}"
    for j in {1..12}; do
        submit mean "$j" "$j" 1 8 03:00:00 "$joined"
    done
fi
if [[ -z "$dry" ]]; then qrls "$root"; fi
echo "Total $count jobs"
