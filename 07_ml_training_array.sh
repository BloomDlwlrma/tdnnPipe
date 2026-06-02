#!/bin/bash
#SBATCH --job-name=smalltest_train_array
#SBATCH --partition=condo_amd
#SBATCH --qos=normal
#SBATCH --time=04:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=32
#SBATCH --mem=64G
#SBATCH --output=/scr/u/u3651388/smalltest/logs/train_array_%A_%a.out
#SBATCH --error=/scr/u/u3651388/smalltest/logs/train_array_%A_%a.err

set -euo pipefail

cd /scr/u/u3651388/smalltest

REPO_DIR=/scr/u/u3651388/REPT-dNN
REPT_OUT=/scr/u/u3651388/smalltest/rept_out
PAIR_DIR=$REPT_OUT/pair_energy/merged
: "${BASIS_TAG:=def2tzvp}"
: "${AO_BASIS:=def2-TZVP}"
SYSTEM=dsgdb9nsd_osvmp2_${BASIS_TAG}
DESCRIPTOR=mp2int_boys_8_locj_lock_locf_fenemat_sym_${AO_BASIS}
TASK_ID=${SLURM_ARRAY_TASK_ID:-0}
SAMPLE_TARGET=${SAMPLE_TARGET:-3}

source "$REPO_DIR/final.conf"
source "$REPO_DIR/search/final.conf"

if ! declare -p int_type_LIST >/dev/null 2>&1; then int_type_LIST=("${int_type:-mp2int}"); fi
if ! declare -p lmo_type_LIST >/dev/null 2>&1; then lmo_type_LIST=("${lmo_type:-boys}"); fi
if ! declare -p qm_method_LIST >/dev/null 2>&1; then qm_method_LIST=("${qm_method:-osvmp2}"); fi
if ! declare -p osv_tol_LIST >/dev/null 2>&1; then osv_tol_LIST=("${osv_tol:-1e-4}"); fi
if ! declare -p Epochs_LIST >/dev/null 2>&1; then Epochs_LIST=("${Epochs:-1}"); fi
if ! declare -p no_hidden_layers_LIST >/dev/null 2>&1; then no_hidden_layers_LIST=("${no_hidden_layers:-3}"); fi
if ! declare -p no_neuron_hidden_layer_LIST >/dev/null 2>&1; then no_neuron_hidden_layer_LIST=("${no_neuron_hidden_layer:-64}"); fi
if ! declare -p activation_hidden_layer_LIST >/dev/null 2>&1; then activation_hidden_layer_LIST=("${activation_hidden_layer:-relu}"); fi
if ! declare -p no_train_LIST >/dev/null 2>&1; then no_train_LIST=(2); fi
if ! declare -p no_valid_LIST >/dev/null 2>&1; then no_valid_LIST=(1); fi
if ! declare -p learning_rate_LIST >/dev/null 2>&1; then learning_rate_LIST=("${learning_rate:-0.0005}"); fi
if ! declare -p decay_LIST >/dev/null 2>&1; then decay_LIST=("${decay:-0.0001}"); fi
if ! declare -p loss_function_LIST >/dev/null 2>&1; then loss_function_LIST=("${loss_function:-mae}"); fi
if ! declare -p batch_norm_LIST >/dev/null 2>&1; then batch_norm_LIST=("${batch_norm:-0}"); fi
if ! declare -p act_l1_value_LIST >/dev/null 2>&1; then act_l1_value_LIST=("${act_l1_value:-0}"); fi
if ! declare -p kernel_l2_value_LIST >/dev/null 2>&1; then kernel_l2_value_LIST=("${kernel_l2_value:-0}"); fi
if ! declare -p pca_LIST >/dev/null 2>&1; then pca_LIST=("${pca:-0}"); fi
if ! declare -p interpolate_LIST >/dev/null 2>&1; then interpolate_LIST=("${interpolate:-0}"); fi

# Keep smalltest split train=1/valid=1/test=1 for 3 molecules unless explicitly disabled.
if (( SAMPLE_TARGET <= 3 )) && [[ "${FORCE_CONF_SPLIT:-0}" != "1" ]]; then
    no_train_LIST=(2)
    no_valid_LIST=(1)
fi

DIM_EP=${#Epochs_LIST[@]}
DIM_HL=${#no_hidden_layers_LIST[@]}
DIM_HN=${#no_neuron_hidden_layer_LIST[@]}
DIM_AC=${#activation_hidden_layer_LIST[@]}
DIM_TR=${#no_train_LIST[@]}
DIM_LR=${#learning_rate_LIST[@]}
DIM_DEC=${#decay_LIST[@]}
DIM_LOSS=${#loss_function_LIST[@]}
DIM_BN=${#batch_norm_LIST[@]}
DIM_L1=${#act_l1_value_LIST[@]}
DIM_KL2=${#kernel_l2_value_LIST[@]}
DIM_PCA=${#pca_LIST[@]}
DIM_IP=${#interpolate_LIST[@]}
DIM_INT=${#int_type_LIST[@]}
DIM_LMO=${#lmo_type_LIST[@]}
DIM_QM=${#qm_method_LIST[@]}
DIM_OSV=${#osv_tol_LIST[@]}

TOTAL_DIM=$((DIM_EP * DIM_HL * DIM_HN * DIM_AC * DIM_TR * DIM_LR * DIM_DEC * DIM_LOSS * DIM_BN * DIM_L1 * DIM_KL2 * DIM_PCA * DIM_IP * DIM_INT * DIM_LMO * DIM_QM * DIM_OSV))
(( TOTAL_DIM == 0 )) && { echo "ERROR: one or more parameter lists are empty" >&2; exit 1; }
(( TASK_ID < TOTAL_DIM )) || { echo "ERROR: SLURM_ARRAY_TASK_ID=${TASK_ID} out of range TOTAL_DIM=${TOTAL_DIM}" >&2; exit 1; }

export Epochs="${Epochs_LIST[$((TASK_ID % DIM_EP))]}"
export no_hidden_layers="${no_hidden_layers_LIST[$(((TASK_ID / DIM_EP) % DIM_HL))]}"
export no_neuron_hidden_layer="${no_neuron_hidden_layer_LIST[$(((TASK_ID / (DIM_EP * DIM_HL)) % DIM_HN))]}"
export activation_hidden_layer="${activation_hidden_layer_LIST[$(((TASK_ID / (DIM_EP * DIM_HL * DIM_HN)) % DIM_AC))]}"
export no_train="[${no_train_LIST[$(((TASK_ID / (DIM_EP * DIM_HL * DIM_HN * DIM_AC)) % DIM_TR))]}]"
export no_valid="[${no_valid_LIST[$(((TASK_ID / (DIM_EP * DIM_HL * DIM_HN * DIM_AC)) % DIM_TR))]}]"

DIV5=$((DIM_EP * DIM_HL * DIM_HN * DIM_AC * DIM_TR))
export learning_rate="${learning_rate_LIST[$(((TASK_ID / DIV5) % DIM_LR))]}"
DIV6=$((DIV5 * DIM_LR))
export decay="${decay_LIST[$(((TASK_ID / DIV6) % DIM_DEC))]}"
DIV7=$((DIV6 * DIM_DEC))
export loss_function="${loss_function_LIST[$(((TASK_ID / DIV7) % DIM_LOSS))]}"
DIV8=$((DIV7 * DIM_LOSS))
export batch_norm="${batch_norm_LIST[$(((TASK_ID / DIV8) % DIM_BN))]}"
DIV9=$((DIV8 * DIM_BN))
export act_l1_value="${act_l1_value_LIST[$(((TASK_ID / DIV9) % DIM_L1))]}"
DIV10=$((DIV9 * DIM_L1))
export kernel_l2_value="${kernel_l2_value_LIST[$(((TASK_ID / DIV10) % DIM_KL2))]}"
DIV11=$((DIV10 * DIM_KL2))
export pca="${pca_LIST[$(((TASK_ID / DIV11) % DIM_PCA))]}"
DIV12=$((DIV11 * DIM_PCA))
export interpolate="${interpolate_LIST[$(((TASK_ID / DIV12) % DIM_IP))]}"
DIV13=$((DIV12 * DIM_IP))
export int_type="${int_type_LIST[$(((TASK_ID / DIV13) % DIM_INT))]}"
DIV14=$((DIV13 * DIM_INT))
export lmo_type="${lmo_type_LIST[$(((TASK_ID / DIV14) % DIM_LMO))]}"
DIV15=$((DIV14 * DIM_LMO))
export qm_method="${qm_method_LIST[$(((TASK_ID / DIV15) % DIM_QM))]}"
DIV16=$((DIV15 * DIM_QM))
export osv_tol="${osv_tol_LIST[$(((TASK_ID / DIV16) % DIM_OSV))]}"

export regularize=$(awk -v v="$act_l1_value" 'BEGIN{print (v==0?0:1)}')
export kernel_regularize=$(awk -v v="$kernel_l2_value" 'BEGIN{print (v==0?0:1)}')

export descriptor="$DESCRIPTOR"
export main_dir="$REPT_OUT"
export dir_pair_ene="$PAIR_DIR"
export output_root="${output_root:-$REPT_OUT/training_array}"
export systems_train="[$SYSTEM]"
export systems_test="[$SYSTEM]"
export x_scaler="${x_scaler:-std}"
export y_scaler="${y_scaler:-std}"
export use_osv="${use_osv:-1}"
export save_model="${save_model:-1}"
export CUDA_VISIBLE_DEVICES="${CUDA_VISIBLE_DEVICES:--1}"
export PROTOCOL_BUFFERS_PYTHON_IMPLEMENTATION="${PROTOCOL_BUFFERS_PYTHON_IMPLEMENTATION:-python}"
export RESULT_FLUSH_THRESHOLD="${RESULT_FLUSH_THRESHOLD:-1000}"
export verbose_interval="${verbose_interval:-100}"
export TF_NUM_INTRAOP_THREADS="${TF_NUM_INTRAOP_THREADS:-16}"
export TF_NUM_INTEROP_THREADS="${TF_NUM_INTEROP_THREADS:-2}"
export OMP_NUM_THREADS="${OMP_NUM_THREADS:-16}"

mkdir -p "$output_root"

basis_key=$(echo "$DESCRIPTOR" | awk -F'_' '{print $NF}' | tr '[:upper:]' '[:lower:]' | tr -d '-')
desc_file="$REPT_OUT/descriptors/${SYSTEM}/${DESCRIPTOR}/descriptors.hdf5"
pair_file="$PAIR_DIR/pene_split_${int_type}_${SYSTEM}_${qm_method}_${osv_tol}_${basis_key}_${lmo_type}.hdf5"

[[ -f "$desc_file" ]] || { echo "ERROR: missing descriptor file: $desc_file" >&2; exit 1; }
[[ -f "$pair_file" ]] || { echo "ERROR: missing merged pair energy: $pair_file" >&2; exit 1; }

param_tag_safe=$(echo "epo${Epochs}_hl${no_hidden_layers}_nhl${no_neuron_hidden_layer}_${activation_hidden_layer}_tr${no_train}_va${no_valid}_lr${learning_rate}_dec${decay}_loss${loss_function}_bn${batch_norm}_l1${act_l1_value}_kl2${kernel_l2_value}_pca${pca}_ip${interpolate}_int${int_type}_lmo${lmo_type}_qm${qm_method}_osv${osv_tol}" | tr -cd 'A-Za-z0-9_')
export RUN_TAG="J${SLURM_JOB_ID:-0}_A${TASK_ID}_${param_tag_safe}"

echo "Task ${TASK_ID}/${TOTAL_DIM}: qm=${qm_method} int=${int_type} lmo=${lmo_type} osv=${osv_tol}"
echo "Descriptor: $desc_file"
echo "Pair file:   $pair_file"

/share1/anaconda/3.11/bin/conda run -p /scr/u/u3651388/conda/envs/tdnn --no-capture-output python \
  "$REPO_DIR/ml_osvmp2.py"
