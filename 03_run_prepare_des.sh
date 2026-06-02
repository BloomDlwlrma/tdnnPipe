#!/bin/bash
#SBATCH --job-name=smalltest_prepare_des
#SBATCH --partition=condo_amd
#SBATCH --qos=normal
#SBATCH --time=2-00:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=128
#SBATCH --mem=128G
#SBATCH --output=/scr/u/u3651388/smalltest/logs/prepare_des_%j.out
#SBATCH --error=/scr/u/u3651388/smalltest/logs/prepare_des_%j.err

set -euo pipefail

cd /scr/u/u3651388/smalltest

: "${BASIS_TAG:=def2tzvp}"
: "${AO_BASIS:=def2-TZVP}"

output_root=/scr/u/u3651388/smalltest/rept_out
raw_dir=/scr/u/u3651388/smalltest/stage/osv/raw_osvmp2_${BASIS_TAG}
raw_fea=$raw_dir/ml_features.hdf5
raw_pene=$raw_dir/pair_energy.hdf5
descriptor_root=$output_root/descriptors/dsgdb9nsd_osvmp2_${BASIS_TAG}
pair_energy_root=$output_root/pair_energy

mkdir -p "$descriptor_root" "$pair_energy_root"

cd /scr/u/u3651388/REPT-dNN

OUTPUT_ROOT=$output_root \
path_raw=$raw_fea \
int_type=mp2int \
basis=$AO_BASIS \
lmo_type=boys \
mol_system=dsgdb9nsd_osvmp2_${BASIS_TAG} \
/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python \
  /scr/u/u3651388/REPT-dNN/ml_feature.py

/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python \
  /scr/u/u3651388/REPT-dNN/split_pair_energ.py \
  --raw_fea "$raw_fea" \
  --raw_pene "$raw_pene" \
  --out_pene "$pair_energy_root/pair_energy_split.hdf5"