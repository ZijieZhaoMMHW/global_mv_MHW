#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source sh/config.sh
dest=$BASE/MHW_core_toolbox_$(date +%Y%m%d_%H%M%S)_$$
ssh gadi "mkdir '$dest'"
scp -r code inputs sh README.md LICENSE.txt NOTICE "gadi:$dest/"
echo "ssh gadi"
echo "cd $dest && bash sh/submit.sh all --dry-run"
