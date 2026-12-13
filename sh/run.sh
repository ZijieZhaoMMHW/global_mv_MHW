#!/bin/bash
#PBS -q normal
#PBS -l jobfs=1GB
#PBS -j oe
set -eo pipefail
cd "$PBS_O_WORKDIR"
source run.conf
export MATLAB_PREFDIR="$PBS_JOBFS/prefs"
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1

if [ "$TASK" = gate ]; then exit 0; fi

module load matlab_licence/utas matlab/R2023b
case "$TASK" in
    sst) expr="fix_sst;extend_sst" ;;
    detect) expr="detect_tile($FIRST)" ;;
    merge) export MHW_ARCHIVE="$(readlink -f "$MHW_ARCHIVE")"; expr="assemble;prepare_domain" ;;
    smooth) expr="smooth_year($FIRST)" ;;
    track) expr="track_mhw" ;;
    pixels) expr="footprints" ;;
    era|mld) expr="for i=$FIRST:$LAST,daily_fields(i,'$TASK');end" ;;
    sample) expr="sample_month($FIRST,$RECLUSTER)" ;;
    labels)
        expr="paper_types"
        if [ "$RECLUSTER" = 1 ]; then expr="cluster_mhw;paper_types"; fi ;;
    spn) expr="for i=$FIRST:$LAST,project_month(i);end" ;;
    mean) expr="reduce_spatial($FIRST)" ;;
    *) exit 2 ;;
esac
matlab -nodisplay -singleCompThread -batch "addpath('code','code/MHW_tracking','-begin');$expr"
