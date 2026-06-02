#!/bin/bash
#SBATCH --job-name=smalltest_osvccsd
#SBATCH --partition=condo_amd
#SBATCH --qos=normal
#SBATCH --time=2-00:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=64G
#SBATCH --output=/scr/u/u3651388/smalltest/logs/osvccsd_%j.out
#SBATCH --error=/scr/u/u3651388/smalltest/logs/osvccsd_%j.err

set -euo pipefail

cd /scr/u/u3651388/smalltest

: "${BASIS_TAG:=def2tzvp}"

raw_fea=/scr/u/u3651388/smalltest/stage/osv/raw_osvmp2_${BASIS_TAG}/ml_features.hdf5
input_out_root=/scr/u/u3651388/smalltest/stage/orca_out
output_root=/scr/u/u3651388/smalltest/stage/osv/raw_osvccsd_${BASIS_TAG}
output_file=$output_root/pair_energy_osvccsd.hdf5

mkdir -p "$input_out_root"

out_count=$(find "$input_out_root" -maxdepth 1 -type f -name '*.out' | wc -l)
if [ "$out_count" -eq 0 ]; then
  echo "No staged ORCA .out files found in $input_out_root. Run 00_sample_ids.sh first." >&2
  exit 1
fi
echo "Using $out_count staged ORCA .out files from $input_out_root"

: "${raw_fea:?Missing raw feature file: $raw_fea}"
: "${input_out_root:?Missing staged ORCA output root: $input_out_root}"

mkdir -p "$output_root"

/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python \
  /scr/u/u3651388/osv_mp2_ml_gen/work/osvccsd/batch_osvccsd_runner.py \
  "$input_out_root/*.out" \
  --output "$output_file" \
  --raw-fea "$raw_fea" \
  --qm-method osvccsd
