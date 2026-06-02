#!/bin/bash
#SBATCH --job-name=smalltest_prepare_des_ccsd
#SBATCH --partition=condo_amd
#SBATCH --qos=normal
#SBATCH --time=2-00:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=32
#SBATCH --mem=128G
#SBATCH --output=/scr/u/u3651388/smalltest/logs/prepare_des_ccsd_%j.out
#SBATCH --error=/scr/u/u3651388/smalltest/logs/prepare_des_ccsd_%j.err

set -euo pipefail

cd /scr/u/u3651388/smalltest

: "${BASIS_TAG:=def2tzvp}"
: "${AO_BASIS:=def2-TZVP}"

output_root=/scr/u/u3651388/smalltest/rept_out
raw_dir=/scr/u/u3651388/smalltest/stage/osv/raw_osvccsd_${BASIS_TAG}
ccsd_pene=$raw_dir/pair_energy_osvccsd.hdf5
ccsdt_pene=$raw_dir/pair_energy_osvccsdt.hdf5

: "${ccsd_pene:?Missing CCSD pair-energy file: $ccsd_pene}"

mkdir -p "$output_root"

cd /scr/u/u3651388/REPT-dNN

OUTPUT_ROOT=$output_root \
BASE_MOL_SYSTEM=dsgdb9nsd_osvccsd_${BASIS_TAG} \
basis=$AO_BASIS \
PAIR_ENERGY_CCSD_SRC=$ccsd_pene \
PAIR_ENERGY_CCSDT_SRC=$ccsdt_pene \
/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output bash \
  /scr/u/u3651388/REPT-dNN/prepare_des_ccsd.sh
