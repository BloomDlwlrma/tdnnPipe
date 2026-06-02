#!/bin/bash
#SBATCH --job-name=smalltest_osvmp2
#SBATCH --partition=intel
#SBATCH --qos=normal
#SBATCH --time=2-00:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=32
#SBATCH --ntasks-per-node=32
#SBATCH --mem=128G
#SBATCH --output=/scr/u/u3651388/smalltest/logs/osvmp2_%j.out
#SBATCH --error=/scr/u/u3651388/smalltest/logs/osvmp2_%j.err

set -euo pipefail

cd /scr/u/u3651388/smalltest

: "${SOURCE_XYZ_ROOT:?Missing SOURCE_XYZ_ROOT}"
: "${UNIVERSE_START:?Missing UNIVERSE_START}"
: "${UNIVERSE_END:?Missing UNIVERSE_END}"
: "${SAMPLE_TARGET:=10000}"
: "${SAMPLE_SEED:=42}"
: "${BASIS_TAG:=def2tzvp}"
: "${AO_BASIS:=def2-TZVP}"
: "${AUXBASIS_HF:=def2-tzvp-jkfit}"
: "${AUXBASIS_MP2:=def2-tzvp-ri}"

selected_ids_file=/scr/u/u3651388/smalltest/ids/selected_ids_${SAMPLE_SEED}_${SAMPLE_TARGET}.txt
output_dir=/scr/u/u3651388/smalltest/stage/osv/raw_osvmp2_${BASIS_TAG}
slot_base=/scr/u/u3651388/smalltest/stage/osv/slots
staging_base=/scr/u/u3651388/smalltest/stage/osv/staging
chk_base=/scr/u/u3651388/smalltest/stage/orca

mkdir -p "$output_dir" "$slot_base" "$staging_base"

WORK_DIR=/scr/u/u3651388/osv_mp2_ml_gen/work \
OUTPUT_DIR=$output_dir \
SLOT_BASE=$slot_base \
STAGING_BASE=$staging_base \
CHK_HF_BASE=$chk_base \
CHK_LOC_BASE=$chk_base \
XYZ_BASE=$SOURCE_XYZ_ROOT \
PASSED_IDS_FILE=$selected_ids_file \
INPUT_LAYOUT=flat \
basis=$AO_BASIS \
auxbasis_hf=$AUXBASIS_HF \
auxbasis_mp2=$AUXBASIS_MP2 \
LOC_MISSING_POLICY=FAIL \
/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python \
  /scr/u/u3651388/osv_mp2_ml_gen/work/batch_osvmp2_runner.py "$UNIVERSE_START" "$UNIVERSE_END" \
  --concurrency 16 \
  --passed-ids-file "$selected_ids_file"