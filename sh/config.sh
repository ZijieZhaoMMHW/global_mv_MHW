#!/bin/bash

# Gadi
BASE=${BASE:-/scratch/v45/zz6006}
SOURCE=${SOURCE:-$BASE/mo_oisst_calendar2020}
PAPER=${PAPER:-$BASE/mo_paper_8565}
RUN=${RUN:-$BASE/MHW_core_runs/$(date +%Y%m%d_%H%M%S)_$$}
PROJECT=${PROJECT:-ng72}
PYTHON=${PYTHON:-$BASE/coraltemp_meow_work/venv/bin/python}

# Data
SST_NC=${SST_NC:-/g/data/ng72/zz6006/mhw_diversity/sst_full_single.nc}
OLD_SST=${OLD_SST:-/g/data/ng72/zz6006/mhw_diversity/sst_full.mat}
MHW_ARCHIVE=${MHW_ARCHIVE:-$SOURCE/inputs/MHW_noaa_full.mat}
NOAA20=${NOAA20:-$BASE/oisst_box3_1982_2025/inputs/reference}
NOAA23=${NOAA23:-$SOURCE/y2023/noaa}

# Options
REBUILD_SST=${REBUILD_SST:-0}
REBUILD_FIELDS=${REBUILD_FIELDS:-0}
RECLUSTER=${RECLUSTER:-0}
