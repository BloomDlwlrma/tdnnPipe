#!/bin/bash
#SBATCH --job-name=smalltest_orca2pyscf
#SBATCH --partition=condo_amd
#SBATCH --qos=normal
#SBATCH --time=2-00:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=32G
#SBATCH --output=/scr/u/u3651388/smalltest/logs/orca2pyscf_%j.out
#SBATCH --error=/scr/u/u3651388/smalltest/logs/orca2pyscf_%j.err

set -euo pipefail

cd /scr/u/u3651388/smalltest

 : "${SAMPLE_TARGET:=10000}"
 : "${SAMPLE_SEED:=42}"
 : "${BASIS_TAG:=def2tzvp}"
 : "${AO_BASIS:=def2-TZVP}"
temp_root=/scr/u/u3651388/smalltest/tmp/orca_${SAMPLE_SEED}_${SAMPLE_TARGET}
input_mkl_root=$temp_root/orca_mkl_osvmp2_${BASIS_TAG}
input_loc_root=$temp_root/orca_locmkl_osvmp2_${BASIS_TAG}
input_xyz_root=$temp_root/xyz_files
input_out_root=$temp_root/orca_out_osvmp2_${BASIS_TAG}
output_stage_root=/scr/u/u3651388/smalltest/stage/orca
input_output_root=$temp_root
output_base_dir=$temp_root/orca2pyscf/source_files/dsgdb9nsd_osvmp2_${BASIS_TAG}
uncached_ids_file=$temp_root/uncached_ids.txt

mkdir -p "$output_stage_root"
if [[ ! -f "$uncached_ids_file" ]]; then
  echo "Missing $uncached_ids_file. Run 00_sample_ids.sh first." >&2
  exit 1
fi

if [[ -s "$uncached_ids_file" ]]; then
  source /scr/u/u3651388/osv_mp2_ml_gen/orca2pyscf/init_mokit.sh

  WORK_ROOT=/scr/u/u3651388/osv_mp2_ml_gen/orca2pyscf \
  OUTPUT_ROOT=$input_output_root \
  XYZ_ROOT=$input_xyz_root \
  MOKIT_BIN=$MOKIT_BIN \
  METHOD=osvmp2 \
    BASIS_TAG=$BASIS_TAG \
    AO_BASIS="$AO_BASIS" \
  START_MOL=${UNIVERSE_START:?Missing UNIVERSE_START} \
  END_MOL=${UNIVERSE_END:?Missing UNIVERSE_END} \
  /share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python \
      /scr/u/u3651388/osv_mp2_ml_gen/orca2pyscf/workflow_orca2pyscf.py
else
  echo "All selected molecules were served from cache. Skipping workflow_orca2pyscf.py"
fi

/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python - "$output_base_dir" "$output_stage_root" "$BASIS_TAG" <<'PY'
from __future__ import annotations

import re
import shutil
import sys
from pathlib import Path

source_root = Path(sys.argv[1])
target_root = Path(sys.argv[2])
basis_tag = sys.argv[3]
target_root.mkdir(parents=True, exist_ok=True)


def normalize(name: str) -> str:
    m = re.match(r"^(hf_mat|loc_var)_(dsgdb9nsd_\d{6})_.*\.chk$", name)
    if m:
        return f"{m.group(1)}_{m.group(2)}_ccsdt_{basis_tag}.chk"
    return re.sub(r"_(?:osvmp2|ccsdt)_[A-Za-z0-9]+\.chk$", f"_ccsdt_{basis_tag}.chk", name)


for chk_path in source_root.rglob("*.chk"):
    if not chk_path.is_file():
        continue
    target_path = target_root / normalize(chk_path.name)
    if target_path.exists() or target_path.is_symlink():
        target_path.unlink()
    shutil.copy2(chk_path, target_path)

print(f"Staged chk files into {target_root}")
PY