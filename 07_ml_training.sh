#!/bin/bash
#SBATCH --job-name=smalltest_train
#SBATCH --partition=condo_amd
#SBATCH --qos=normal
#SBATCH --time=04:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=32
#SBATCH --mem=64G
#SBATCH --output=/scr/u/u3651388/smalltest/logs/train_%j.out
#SBATCH --error=/scr/u/u3651388/smalltest/logs/train_%j.err

set -euo pipefail

cd /scr/u/u3651388/smalltest

REPO_DIR=/scr/u/u3651388/REPT-dNN
REPT_OUT=/scr/u/u3651388/smalltest/rept_out
PAIR_DIR=$REPT_OUT/pair_energy/merged
: "${BASIS_TAG:=def2tzvp}"
: "${AO_BASIS:=def2-TZVP}"
SYSTEM=dsgdb9nsd_osvmp2_${BASIS_TAG}
DESCRIPTOR=mp2int_boys_8_locj_lock_locf_fenemat_sym_${AO_BASIS}
TRAIN_TARGET="${TRAIN_TARGET:-ccsd}"

case "${TRAIN_TARGET,,}" in
  mp2)
    qm_method=osvmp2
    ;;
  ccsd)
    qm_method=osvccsd
    ;;
  ccsdt)
    qm_method=osvccsd-t
    ;;
  *)
    echo "ERROR: unsupported TRAIN_TARGET=$TRAIN_TARGET (expected mp2|ccsd|ccsdt)" >&2
    exit 1
    ;;
esac

# Split with 3 molecules total: train=1, valid=1, test=1.
export Epochs="${Epochs:-1}"
export no_hidden_layers="${no_hidden_layers:-3}"
export no_neuron_hidden_layer="${no_neuron_hidden_layer:-64}"
export activation_hidden_layer="${activation_hidden_layer:-relu}"
export no_train="${no_train:-[2]}"
export no_valid="${no_valid:-[1]}"

export learning_rate="${learning_rate:-0.0005}"
export decay="${decay:-0.0001}"
export loss_function="${loss_function:-mae}"
export batch_norm="${batch_norm:-0}"
export regularize="${regularize:-0}"
export act_l1_value="${act_l1_value:-0}"
export kernel_regularize="${kernel_regularize:-0}"
export kernel_l2_value="${kernel_l2_value:-0}"
export pca="${pca:-0}"
export interpolate="${interpolate:-0}"

export int_type="${int_type:-mp2int}"
export lmo_type="${lmo_type:-boys}"
export qm_method
export osv_tol="${osv_tol:-1e-4}"
export descriptor="$DESCRIPTOR"

export main_dir="$REPT_OUT"
export dir_pair_ene="$PAIR_DIR"
export output_root="${output_root:-$REPT_OUT/training}"
export systems_train="[${SYSTEM}]"
export systems_test="[${SYSTEM}]"
export x_scaler="${x_scaler:-std}"
export y_scaler="${y_scaler:-std}"
export use_osv="${use_osv:-1}"
export save_model="${save_model:-1}"
export CUDA_VISIBLE_DEVICES="${CUDA_VISIBLE_DEVICES:--1}"
export PROTOCOL_BUFFERS_PYTHON_IMPLEMENTATION="${PROTOCOL_BUFFERS_PYTHON_IMPLEMENTATION:-python}"

mkdir -p "$output_root"

basis_key=$(echo "$DESCRIPTOR" | awk -F'_' '{print $NF}' | tr '[:upper:]' '[:lower:]' | tr -d '-')
pair_file="$PAIR_DIR/pene_split_${int_type}_${SYSTEM}_${qm_method}_${osv_tol}_${basis_key}_${lmo_type}.hdf5"
desc_file="$REPT_OUT/descriptors/${SYSTEM}/${DESCRIPTOR}/descriptors.hdf5"

[[ -f "$desc_file" ]] || { echo "ERROR: missing descriptor file: $desc_file" >&2; exit 1; }
[[ -f "$pair_file" ]] || { echo "ERROR: missing merged pair energy: $pair_file" >&2; exit 1; }

echo "Training target: $TRAIN_TARGET"
echo "QM method: $qm_method"
echo "Descriptor: $desc_file"
echo "Pair energy: $pair_file"
echo "Split config: no_train=$no_train no_valid=$no_valid => train=1 valid=1 test=1 (for 3 mols)"

/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python \
  "$REPO_DIR/ml_osvmp2.py"
