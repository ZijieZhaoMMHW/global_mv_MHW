#!/bin/bash
#PBS -q normal
#PBS -l jobfs=1GB
#PBS -j oe
set -eo pipefail
cd "$PBS_O_WORKDIR"
source run.conf
export MATLAB_PREFDIR="$PBS_JOBFS/prefs"
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1

case "$TASK" in
    gate) exit 0 ;;
    build|era|mld|sample|radius)
        module load python3/3.11.7 netcdf
        case "$TASK" in
            build) g++ -O3 -std=c++11 code/monthly_mean.cpp $(nc-config --cflags --libs) -o code/monthly_mean ;;
            era|mld) "$PYTHON" "code/$TASK.py" $(seq "$FIRST" "$LAST") ;;
            radius) "$PYTHON" code/radius.py ;;
            sample)
                "$PYTHON" code/sample.py "$FIRST" era
                "$PYTHON" code/bran_clim.py "$FIRST"
                if [ "$RECLUSTER" = 1 ]; then
                    "$PYTHON" code/sample.py "$FIRST" mld
                fi ;;
        esac
        exit 0 ;;
esac

module load matlab_licence/utas matlab/R2023b
case "$TASK" in
    sst) expr="fix_sst;extend_sst" ;;
    detect) expr="detect_tile($FIRST)" ;;
    merge) export MHW_ARCHIVE="$(readlink -f "$MHW_ARCHIVE")"; expr="assemble;prepare_domain" ;;
    smooth) expr="smooth_year($FIRST)" ;;
    track) expr="track_mhw" ;;
    pixels) expr="footprints" ;;
    labels)
        expr="paper_types"
        if [ "$RECLUSTER" = 1 ]; then expr="cluster_mhw;paper_types"; fi ;;
    spn) expr="for i=$FIRST:$LAST,project_month(i);end" ;;
    mean) expr="reduce_spatial($FIRST)" ;;
    *) exit 2 ;;
esac
matlab -nodisplay -singleCompThread -batch "addpath('code','-begin');$expr"
