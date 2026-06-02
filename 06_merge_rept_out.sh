#!/bin/bash
#SBATCH --job-name=smalltest_merge
#SBATCH --partition=condo_amd
#SBATCH --qos=normal
#SBATCH --time=02:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --output=/scr/u/u3651388/smalltest/logs/merge_%j.out
#SBATCH --error=/scr/u/u3651388/smalltest/logs/merge_%j.err

set -euo pipefail

cd /scr/u/u3651388/smalltest

REPT_ROOT=/scr/u/u3651388/REPT-dNN
REPT_OUT=/scr/u/u3651388/smalltest/rept_out
PYTHON_BIN=(/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python)
: "${BASIS_TAG:=def2tzvp}"
: "${AO_BASIS:=def2-TZVP}"

DESCRIPTOR_BASIS_LABEL=$AO_BASIS

MP2_SYSTEM=dsgdb9nsd_osvmp2_${BASIS_TAG}
CCSD_CHUNK_SYSTEM=dsgdb9nsd_osvccsd_${BASIS_TAG}
DESCRIPTOR=mp2int_boys_8_locj_lock_locf_fenemat_sym_${DESCRIPTOR_BASIS_LABEL}
INT_TYPE=mp2int
LMO_TYPE=boys
OSV_TOL=1e-4
BASIS=$BASIS_TAG

PAIR_DIR="$REPT_OUT/pair_energy"
PAIR_MERGED_DIR="$PAIR_DIR/merged"
DESC_SYSTEM_DIR="$REPT_OUT/descriptors/$MP2_SYSTEM"
DESC_MERGED_DIR="$DESC_SYSTEM_DIR/merged"

mkdir -p "$PAIR_MERGED_DIR" "$DESC_MERGED_DIR"

# 1) Descriptor merge: keep source descriptors for reruns; only update merged output.
mapfile -t DESC_CHUNKS < <(find "$DESC_SYSTEM_DIR" -type f -path "*/$DESCRIPTOR/descriptors.hdf5" | sort -V)
echo "Descriptor chunks found: ${#DESC_CHUNKS[@]}"
if (( ${#DESC_CHUNKS[@]} == 0 )); then
  echo "ERROR: no descriptor chunks found under $DESC_SYSTEM_DIR"
  exit 1
fi
"${PYTHON_BIN[@]}" "$REPT_ROOT/collect_h5.py" "${DESC_CHUNKS[@]}" -o "$DESC_MERGED_DIR/descriptors.hdf5" --overwrite

# 2) Validate and remove corrupted split chunks before merge.
"${PYTHON_BIN[@]}" - <<'PY'
import os
from glob import glob

import h5py

pair_dir = "/scr/u/u3651388/smalltest/rept_out/pair_energy"
basis_tag = os.environ.get("BASIS_TAG", "def2tzvp")
ccsd_system = f"dsgdb9nsd_osvccsd_{basis_tag}"
patterns = [
  os.path.join(pair_dir, f"pair_energy_ccsd_{ccsd_system}_*.split.hdf5"),
  os.path.join(pair_dir, f"pair_energy_ccsdt_{ccsd_system}_*.split.hdf5"),
]

removed = []
for pattern in patterns:
    for path in sorted(glob(pattern)):
        size = os.path.getsize(path) if os.path.isfile(path) else 0
        if size <= 2048:
            os.unlink(path)
            removed.append((path, f"truncated size={size}"))
            continue
        try:
            with h5py.File(path, "r") as handle:
                _ = list(handle.keys())
        except Exception as exc:
            os.unlink(path)
            removed.append((path, f"{type(exc).__name__}: {exc}"))

if removed:
    print("Removed corrupted pair-energy chunks:")
    for path, reason in removed:
        print(f"  - {path}")
        print(f"    {reason}")
else:
    print("No corrupted pair-energy chunks found during cleanup.")
PY

# 3) MP2 split merge (single-file copy into canonical merged filename).
MP2_SRC="$PAIR_DIR/pair_energy_split.hdf5"
MP2_DEST="$PAIR_MERGED_DIR/pene_split_${INT_TYPE}_${MP2_SYSTEM}_osvmp2_${OSV_TOL}_${BASIS}_${LMO_TYPE}.hdf5"
[[ -f "$MP2_SRC" ]] || { echo "ERROR: missing MP2 split file: $MP2_SRC"; exit 1; }
"${PYTHON_BIN[@]}" "$REPT_ROOT/collect_h5.py" "$MP2_SRC" -o "$MP2_DEST" --overwrite
rm -f "$MP2_SRC"

# 4) CCSD split merge.
mapfile -t CCSD_SPLIT_CHUNKS < <(find "$PAIR_DIR" -maxdepth 1 -type f -name "pair_energy_ccsd_${CCSD_CHUNK_SYSTEM}_*.split.hdf5" | sort -V)
echo "CCSD split chunks found: ${#CCSD_SPLIT_CHUNKS[@]}"
if (( ${#CCSD_SPLIT_CHUNKS[@]} > 0 )); then
  CCSD_DEST="$PAIR_MERGED_DIR/pene_split_${INT_TYPE}_${MP2_SYSTEM}_osvccsd_${OSV_TOL}_${BASIS}_${LMO_TYPE}.hdf5"
  "${PYTHON_BIN[@]}" "$REPT_ROOT/collect_h5.py" "${CCSD_SPLIT_CHUNKS[@]}" -o "$CCSD_DEST" --overwrite
fi

# 5) CCSD(T) split merge.
mapfile -t CCSDT_SPLIT_CHUNKS < <(find "$PAIR_DIR" -maxdepth 1 -type f -name "pair_energy_ccsdt_${CCSD_CHUNK_SYSTEM}_*.split.hdf5" | sort -V)
echo "CCSD(T) split chunks found: ${#CCSDT_SPLIT_CHUNKS[@]}"
if (( ${#CCSDT_SPLIT_CHUNKS[@]} > 0 )); then
  CCSDT_DEST="$PAIR_MERGED_DIR/pene_split_${INT_TYPE}_${MP2_SYSTEM}_osvccsd-t_${OSV_TOL}_${BASIS}_${LMO_TYPE}.hdf5"
  "${PYTHON_BIN[@]}" "$REPT_ROOT/collect_h5.py" "${CCSDT_SPLIT_CHUNKS[@]}" -o "$CCSDT_DEST" --overwrite
fi

# 6) Clean pair-energy chunk files after successful merge.
find "$PAIR_DIR" -maxdepth 1 -type f \( \
  -name "pair_energy_ccsd_${CCSD_CHUNK_SYSTEM}_*.hdf5" -o \
  -name "pair_energy_ccsdt_${CCSD_CHUNK_SYSTEM}_*.hdf5" \
\) -print -delete

echo "Merge complete. Outputs:"
echo "  - $DESC_MERGED_DIR/descriptors.hdf5"
echo "  - $PAIR_MERGED_DIR/pene_split_${INT_TYPE}_${MP2_SYSTEM}_osvmp2_${OSV_TOL}_${BASIS}_${LMO_TYPE}.hdf5"
echo "  - $PAIR_MERGED_DIR/pene_split_${INT_TYPE}_${MP2_SYSTEM}_osvccsd_${OSV_TOL}_${BASIS}_${LMO_TYPE}.hdf5 (if CCSD chunks existed)"
echo "  - $PAIR_MERGED_DIR/pene_split_${INT_TYPE}_${MP2_SYSTEM}_osvccsd-t_${OSV_TOL}_${BASIS}_${LMO_TYPE}.hdf5 (if CCSD(T) chunks existed)"
