#!/bin/bash
#SBATCH --job-name=smalltest_ids
#SBATCH --partition=condo_amd
#SBATCH --qos=normal
#SBATCH --time=00:20:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --output=/scr/u/u3651388/smalltest/logs/ids_%j.out
#SBATCH --error=/scr/u/u3651388/smalltest/logs/ids_%j.err

set -euo pipefail

cd /scr/u/u3651388/smalltest

: "${SAMPLE_TARGET:=10000}"
: "${SAMPLE_SEED:=42}"
: "${BASIS_TAG:=def2tzvp}"

selected_ids_file=/scr/u/u3651388/smalltest/ids/selected_ids_${SAMPLE_SEED}_${SAMPLE_TARGET}.txt
temp_root=/scr/u/u3651388/smalltest/tmp/orca_${SAMPLE_SEED}_${SAMPLE_TARGET}
input_mkl_root=$temp_root/orca_mkl_osvmp2_${BASIS_TAG}
input_loc_root=$temp_root/orca_locmkl_osvmp2_${BASIS_TAG}
input_xyz_root=$temp_root/xyz_files
input_out_root=$temp_root/orca_out_osvmp2_${BASIS_TAG}
output_stage_root=/scr/u/u3651388/smalltest/stage/orca
output_out_stage_root=/scr/u/u3651388/smalltest/stage/orca_out
cache_root_lustre=/lustre1/g/chem_yangjun/u3651388/osv_mp2_ml_gen/orca2pyscf/source_files/dsgdb9nsd_ccsdt_${BASIS_TAG}
cache_root_local_osv=/scr/u/u3651388/osv_mp2_ml_gen/orca2pyscf/source_files/dsgdb9nsd_osvmp2_${BASIS_TAG}
cache_root_local_ccsdt=/scr/u/u3651388/osv_mp2_ml_gen/orca2pyscf/source_files/dsgdb9nsd_ccsdt_${BASIS_TAG}
uncached_ids_file=$temp_root/uncached_ids.txt

mkdir -p /scr/u/u3651388/smalltest/ids

candidate_dir=/scr/u/u3651388/smalltest/ids
candidate_out=$candidate_dir/available_ids_${BASIS_TAG}_out.txt
candidate_mkl=$candidate_dir/available_ids_${BASIS_TAG}_mkl.txt
candidate_loc=$candidate_dir/available_ids_${BASIS_TAG}_loc.txt
candidate_xyz=$candidate_dir/available_ids_${BASIS_TAG}_xyz.txt
candidate_file=$candidate_dir/available_ids_${BASIS_TAG}_${SAMPLE_SEED}.txt

find \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_out_ccsdt_${BASIS_TAG}/1_16000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_out_ccsdt_${BASIS_TAG}/16001_32000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_out_ccsdt_${BASIS_TAG}/32001_48000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_out_ccsdt_${BASIS_TAG}/48001_64000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_out_ccsdt_${BASIS_TAG}/64001_80000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_out_ccsdt_${BASIS_TAG}/80001_96000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_out_ccsdt_${BASIS_TAG}/96001_112000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_out_ccsdt_${BASIS_TAG}/112001_128000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_out_ccsdt_${BASIS_TAG}/128001_144000 \
  -maxdepth 1 -type f -name '*.out' -printf '%f\n' \
  | sed -n "s/^dsgdb9nsd_\\([0-9][0-9]*\\)_ccsdt_${BASIS_TAG}\\.out$/\\1/p" \
  | sort -n -u > "$candidate_out"

find \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_mkl_ccsdt_${BASIS_TAG}/1_16000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_mkl_ccsdt_${BASIS_TAG}/16001_32000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_mkl_ccsdt_${BASIS_TAG}/32001_48000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_mkl_ccsdt_${BASIS_TAG}/48001_64000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_mkl_ccsdt_${BASIS_TAG}/64001_80000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_mkl_ccsdt_${BASIS_TAG}/80001_96000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_mkl_ccsdt_${BASIS_TAG}/96001_112000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_mkl_ccsdt_${BASIS_TAG}/112001_128000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_mkl_ccsdt_${BASIS_TAG}/128001_144000 \
  -maxdepth 1 -type f -name '*.mkl' -printf '%f\n' \
  | sed -n "s/^dsgdb9nsd_\\([0-9][0-9]*\\)_ccsdt_${BASIS_TAG}\\.mkl$/\\1/p" \
  | sort -n -u > "$candidate_mkl"

find \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_locmkl_ccsdt_${BASIS_TAG}/1_16000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_locmkl_ccsdt_${BASIS_TAG}/16001_32000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_locmkl_ccsdt_${BASIS_TAG}/32001_48000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_locmkl_ccsdt_${BASIS_TAG}/48001_64000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_locmkl_ccsdt_${BASIS_TAG}/64001_80000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_locmkl_ccsdt_${BASIS_TAG}/80001_96000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_locmkl_ccsdt_${BASIS_TAG}/96001_112000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_locmkl_ccsdt_${BASIS_TAG}/112001_128000 \
  /lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_locmkl_ccsdt_${BASIS_TAG}/128001_144000 \
  -maxdepth 1 -type f -name '*_loc.mkl' -printf '%f\n' \
  | sed -n "s/^dsgdb9nsd_\\([0-9][0-9]*\\)_ccsdt_${BASIS_TAG}_loc\\.mkl$/\\1/p" \
  | sort -n -u > "$candidate_loc"

find /lustre1/g/chem_yangjun/u3651388/osv_mp2_ml_gen/orca2pyscf/xyz_files -maxdepth 1 -type f -name '*.xyz' -printf '%f\n' \
  | sed -n 's/^dsgdb9nsd_\([0-9][0-9]*\)\.xyz$/\1/p' \
  | sort -n -u > "$candidate_xyz"

comm -12 "$candidate_out" "$candidate_mkl" | comm -12 - "$candidate_loc" | comm -12 - "$candidate_xyz" > "$candidate_file"

echo "Wrote $(wc -l < "$candidate_file") candidate IDs to $candidate_file"

/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python \
  /scr/u/u3651388/smalltest/sample_ids.py \
  --ids-file "$candidate_file" \
  --target-size "$SAMPLE_TARGET" \
  --seed "$SAMPLE_SEED" \
  --output "$selected_ids_file"

rm -rf "$temp_root"
mkdir -p "$input_mkl_root" "$input_loc_root" "$input_xyz_root" "$input_out_root" "$output_stage_root" "$output_out_stage_root"
rm -f "$output_stage_root"/*.chk
rm -f "$output_out_stage_root"/*.out

/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python - \
  "$selected_ids_file" "$input_mkl_root" "$input_loc_root" "$input_xyz_root" "$input_out_root" \
  "$output_stage_root" "$output_out_stage_root" "$uncached_ids_file" "$cache_root_lustre" "$cache_root_local_osv" "$cache_root_local_ccsdt" "$BASIS_TAG" <<'PY'
from __future__ import annotations

import re
import shutil
import sys
from pathlib import Path

ids_file = Path(sys.argv[1])
input_mkl_root = Path(sys.argv[2])
input_loc_root = Path(sys.argv[3])
input_xyz_root = Path(sys.argv[4])
input_out_root = Path(sys.argv[5])
output_stage_root = Path(sys.argv[6])
output_out_stage_root = Path(sys.argv[7])
uncached_ids_file = Path(sys.argv[8])
cache_root_lustre = Path(sys.argv[9])
cache_root_local_osv = Path(sys.argv[10])
cache_root_local_ccsdt = Path(sys.argv[11])
basis_tag = sys.argv[12]

XYZ_ROOT = Path("/lustre1/g/chem_yangjun/u3651388/osv_mp2_ml_gen/orca2pyscf/xyz_files")

CHUNKS = [
  (1, 16000),
  (16001, 32000),
  (32001, 48000),
  (48001, 64000),
  (64001, 80000),
  (80001, 96000),
  (96001, 112000),
  (112001, 128000),
  (128001, 144000),
]


def chunk_dir(base: str, mol_id: int) -> Path:
  for start, end in CHUNKS:
    if start <= mol_id <= end:
      return Path(base) / f"{start}_{end}"
  raise ValueError(f"ID out of supported range: {mol_id}")


def chunk_tag(mol_id: int) -> str:
  for start, end in CHUNKS:
    if start <= mol_id <= end:
      return f"{start}_{end}"
  raise ValueError(f"ID out of supported range: {mol_id}")


def find_unique(root: Path, pattern: str) -> Path:
  matches = [path for path in root.glob(pattern) if path.is_file()]
  if not matches:
    raise FileNotFoundError(f"No file matching {pattern} under {root}")
  if len(matches) > 1:
    raise RuntimeError(f"Multiple files matching {pattern} under {root}: {matches[:5]}")
  return matches[0]


def normalize_chk_name(name: str) -> str:
  m = re.match(r"^(hf_mat|loc_var)_(dsgdb9nsd_\d{6})_.*\.chk$", name)
  if m:
    return f"{m.group(1)}_{m.group(2)}_ccsdt_{basis_tag}.chk"
  return re.sub(r"_(?:osvmp2|ccsdt)_[A-Za-z0-9]+\.chk$", f"_ccsdt_{basis_tag}.chk", name)


def find_cached_chk_pair(cache_root: Path, chunk: str, mol_label: str):
  base = cache_root / chunk
  if not base.is_dir():
    return None

  for suffix in (f"ccsdt_{basis_tag}", f"osvmp2_{basis_tag}"):
    hf = base / f"hf_mat_{mol_label}_{suffix}.chk"
    loc = base / f"loc_var_{mol_label}_{suffix}.chk"
    if hf.is_file() and loc.is_file():
      return hf, loc

  hf_all = sorted(path for path in base.glob(f"hf_mat_{mol_label}_*.chk") if path.is_file())
  loc_all = sorted(path for path in base.glob(f"loc_var_{mol_label}_*.chk") if path.is_file())
  if hf_all and loc_all:
    return hf_all[0], loc_all[0]
  return None


def stage_cached_pair(hf_path: Path, loc_path: Path) -> None:
  output_stage_root.mkdir(parents=True, exist_ok=True)
  hf_dest = output_stage_root / normalize_chk_name(hf_path.name)
  loc_dest = output_stage_root / normalize_chk_name(loc_path.name)
  shutil.copy2(hf_path, hf_dest)
  shutil.copy2(loc_path, loc_dest)


selected = [int(line.strip()) for line in ids_file.read_text().splitlines() if line.strip()]
if not selected:
  raise SystemExit(f"No selected IDs found in {ids_file}")

output_out_stage_root.mkdir(parents=True, exist_ok=True)

cached = 0
staged_for_workflow = 0
uncached = []
for mol_id in sorted(selected):
  mol_label = f"dsgdb9nsd_{mol_id:06d}"
  chunk = chunk_tag(mol_id)
  out_root = chunk_dir(f"/lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_out_ccsdt_{basis_tag}", mol_id)
  prefix = f"{mol_label}_ccsdt_{basis_tag}"
  out = find_unique(out_root, f"{prefix}.out")

  out_stage_dest = output_out_stage_root / out.name
  if out_stage_dest.exists() or out_stage_dest.is_symlink():
    out_stage_dest.unlink()
  shutil.copy2(out, out_stage_dest)

  cache_pair = (
    find_cached_chk_pair(cache_root_lustre, chunk, mol_label)
    or find_cached_chk_pair(cache_root_local_ccsdt, chunk, mol_label)
    or find_cached_chk_pair(cache_root_local_osv, chunk, mol_label)
  )
  if cache_pair is not None:
    stage_cached_pair(*cache_pair)
    cached += 1
    continue

  mkl_root = chunk_dir(f"/lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_mkl_ccsdt_{basis_tag}", mol_id)
  loc_root = chunk_dir(f"/lustre1/g/chem_yangjun/u3651388/qm9_reaction_eng/qm9_orca_work/qm9_orca_work_mole/orca_output/orca_locmkl_ccsdt_{basis_tag}", mol_id)

  mkl = find_unique(mkl_root, f"{prefix}.mkl")
  loc = find_unique(loc_root, f"{prefix}_loc.mkl")
  xyz = find_unique(XYZ_ROOT, f"{mol_label}.xyz")

  mkl_dest = input_mkl_root / mkl_root.name / mkl.name
  loc_dest = input_loc_root / loc_root.name / loc.name
  out_dest = input_out_root / out_root.name / out.name
  mkl_dest.parent.mkdir(parents=True, exist_ok=True)
  loc_dest.parent.mkdir(parents=True, exist_ok=True)
  out_dest.parent.mkdir(parents=True, exist_ok=True)

  shutil.copy2(mkl, mkl_dest)
  shutil.copy2(loc, loc_dest)
  shutil.copy2(out, out_dest)
  shutil.copy2(xyz, input_xyz_root / xyz.name)

  staged_for_workflow += 1
  uncached.append(mol_id)

uncached_ids_file.parent.mkdir(parents=True, exist_ok=True)
uncached_ids_file.write_text("".join(f"{mol_id}\n" for mol_id in uncached))

print(
  f"Prepared {len(selected)} molecules: "
  f"cache_hit={cached}, cache_miss={len(uncached)}, staged_for_workflow={staged_for_workflow}"
)
PY