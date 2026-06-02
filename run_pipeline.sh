#!/bin/bash
set -euo pipefail

# Configuration: edit these values here if needed. No external CLI args required.
SOURCE_MKL_ROOT="/scr/u/u3651388/smalltest/source_mkl"
SOURCE_LOC_MKL_ROOT="/scr/u/u3651388/smalltest/source_loc_mkl"
UNIVERSE_START=1
UNIVERSE_END=133885
SAMPLE_TARGET=3
SAMPLE_SEED=42
BASIS_TAG="${BASIS_TAG:-def2tzvp}"
AO_BASIS="${AO_BASIS:-}"
AUXBASIS_HF="${AUXBASIS_HF:-}"
AUXBASIS_MP2="${AUXBASIS_MP2:-}"

if [[ -z "$AO_BASIS" || -z "$AUXBASIS_HF" || -z "$AUXBASIS_MP2" ]]; then
	case "$BASIS_TAG" in
		augccpvtz)
			AO_BASIS=${AO_BASIS:-aug-CC-pVTZ}
			AUXBASIS_HF=${AUXBASIS_HF:-aug-cc-pvtz-jkfit}
			AUXBASIS_MP2=${AUXBASIS_MP2:-aug-cc-pvtz-ri}
			;;
		def2tzvp)
			AO_BASIS=${AO_BASIS:-def2-TZVP}
			AUXBASIS_HF=${AUXBASIS_HF:-def2-tzvp-jkfit}
			AUXBASIS_MP2=${AUXBASIS_MP2:-def2-tzvp-ri}
			;;
		*)
			echo "ERROR: unsupported BASIS_TAG=$BASIS_TAG (expected augccpvtz|def2tzvp)" >&2
			exit 1
			;;
	esac
fi

SOURCE_XYZ_ROOT="/scr/u/u3651388/smalltest/tmp/orca_${SAMPLE_SEED}_${SAMPLE_TARGET}/xyz_files"
TRAIN_TARGET="${TRAIN_TARGET:-ccsd}"

REPO_DIR="/scr/u/u3651388/REPT-dNN"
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

# Keep train/valid/test split as 1/1/1 for smalltest default SAMPLE_TARGET=3.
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
(( TOTAL_DIM > 0 )) || { echo "ERROR: computed TOTAL_DIM=$TOTAL_DIM from configs" >&2; exit 1; }
ARRAY_END=$((TOTAL_DIM - 1))

# Export an explicit list of variables to sbatch (avoid --export=ALL)
export SOURCE_MKL_ROOT SOURCE_LOC_MKL_ROOT SOURCE_XYZ_ROOT UNIVERSE_START UNIVERSE_END SAMPLE_TARGET SAMPLE_SEED TRAIN_TARGET ARRAY_END BASIS_TAG AO_BASIS AUXBASIS_HF AUXBASIS_MP2

cd /scr/u/u3651388/smalltest
mkdir -p /scr/u/u3651388/smalltest/logs

sample_job=$(sbatch --parsable --export=SOURCE_MKL_ROOT="$SOURCE_MKL_ROOT",SOURCE_LOC_MKL_ROOT="$SOURCE_LOC_MKL_ROOT",SOURCE_XYZ_ROOT="$SOURCE_XYZ_ROOT",UNIVERSE_START="$UNIVERSE_START",UNIVERSE_END="$UNIVERSE_END",SAMPLE_TARGET="$SAMPLE_TARGET",SAMPLE_SEED="$SAMPLE_SEED",TRAIN_TARGET="$TRAIN_TARGET",BASIS_TAG="$BASIS_TAG",AO_BASIS="$AO_BASIS",AUXBASIS_HF="$AUXBASIS_HF",AUXBASIS_MP2="$AUXBASIS_MP2" /scr/u/u3651388/smalltest/00_sample_ids.sh)
orca_job=$(sbatch --parsable --export=SOURCE_MKL_ROOT="$SOURCE_MKL_ROOT",SOURCE_LOC_MKL_ROOT="$SOURCE_LOC_MKL_ROOT",SOURCE_XYZ_ROOT="$SOURCE_XYZ_ROOT",UNIVERSE_START="$UNIVERSE_START",UNIVERSE_END="$UNIVERSE_END",SAMPLE_TARGET="$SAMPLE_TARGET",SAMPLE_SEED="$SAMPLE_SEED",TRAIN_TARGET="$TRAIN_TARGET",BASIS_TAG="$BASIS_TAG",AO_BASIS="$AO_BASIS",AUXBASIS_HF="$AUXBASIS_HF",AUXBASIS_MP2="$AUXBASIS_MP2" --dependency=afterany:"$sample_job" /scr/u/u3651388/smalltest/01_run_orca2pyscf.sh)
osv_job=$(sbatch --parsable --export=SOURCE_MKL_ROOT="$SOURCE_MKL_ROOT",SOURCE_LOC_MKL_ROOT="$SOURCE_LOC_MKL_ROOT",SOURCE_XYZ_ROOT="$SOURCE_XYZ_ROOT",UNIVERSE_START="$UNIVERSE_START",UNIVERSE_END="$UNIVERSE_END",SAMPLE_TARGET="$SAMPLE_TARGET",SAMPLE_SEED="$SAMPLE_SEED",TRAIN_TARGET="$TRAIN_TARGET",BASIS_TAG="$BASIS_TAG",AO_BASIS="$AO_BASIS",AUXBASIS_HF="$AUXBASIS_HF",AUXBASIS_MP2="$AUXBASIS_MP2" --dependency=afterany:"$orca_job" /scr/u/u3651388/smalltest/02_run_osvmp2.sh)
prep_job=$(sbatch --parsable --export=SOURCE_MKL_ROOT="$SOURCE_MKL_ROOT",SOURCE_LOC_MKL_ROOT="$SOURCE_LOC_MKL_ROOT",SOURCE_XYZ_ROOT="$SOURCE_XYZ_ROOT",UNIVERSE_START="$UNIVERSE_START",UNIVERSE_END="$UNIVERSE_END",SAMPLE_TARGET="$SAMPLE_TARGET",SAMPLE_SEED="$SAMPLE_SEED",TRAIN_TARGET="$TRAIN_TARGET",BASIS_TAG="$BASIS_TAG",AO_BASIS="$AO_BASIS",AUXBASIS_HF="$AUXBASIS_HF",AUXBASIS_MP2="$AUXBASIS_MP2" --dependency=afterany:"$osv_job" /scr/u/u3651388/smalltest/03_run_prepare_des.sh)
ccsd_job=$(sbatch --parsable --export=SOURCE_MKL_ROOT="$SOURCE_MKL_ROOT",SOURCE_LOC_MKL_ROOT="$SOURCE_LOC_MKL_ROOT",SOURCE_XYZ_ROOT="$SOURCE_XYZ_ROOT",UNIVERSE_START="$UNIVERSE_START",UNIVERSE_END="$UNIVERSE_END",SAMPLE_TARGET="$SAMPLE_TARGET",SAMPLE_SEED="$SAMPLE_SEED",TRAIN_TARGET="$TRAIN_TARGET",BASIS_TAG="$BASIS_TAG",AO_BASIS="$AO_BASIS",AUXBASIS_HF="$AUXBASIS_HF",AUXBASIS_MP2="$AUXBASIS_MP2" --dependency=afterany:"$osv_job" /scr/u/u3651388/smalltest/04_run_osvccsd.sh)
ccsd_prep_job=$(sbatch --parsable --export=SOURCE_MKL_ROOT="$SOURCE_MKL_ROOT",SOURCE_LOC_MKL_ROOT="$SOURCE_LOC_MKL_ROOT",SOURCE_XYZ_ROOT="$SOURCE_XYZ_ROOT",UNIVERSE_START="$UNIVERSE_START",UNIVERSE_END="$UNIVERSE_END",SAMPLE_TARGET="$SAMPLE_TARGET",SAMPLE_SEED="$SAMPLE_SEED",TRAIN_TARGET="$TRAIN_TARGET",BASIS_TAG="$BASIS_TAG",AO_BASIS="$AO_BASIS",AUXBASIS_HF="$AUXBASIS_HF",AUXBASIS_MP2="$AUXBASIS_MP2" --dependency=afterany:"$ccsd_job" /scr/u/u3651388/smalltest/05_run_prepare_des_ccsd.sh)
merge_job=$(sbatch --parsable --export=SOURCE_MKL_ROOT="$SOURCE_MKL_ROOT",SOURCE_LOC_MKL_ROOT="$SOURCE_LOC_MKL_ROOT",SOURCE_XYZ_ROOT="$SOURCE_XYZ_ROOT",UNIVERSE_START="$UNIVERSE_START",UNIVERSE_END="$UNIVERSE_END",SAMPLE_TARGET="$SAMPLE_TARGET",SAMPLE_SEED="$SAMPLE_SEED",TRAIN_TARGET="$TRAIN_TARGET",BASIS_TAG="$BASIS_TAG",AO_BASIS="$AO_BASIS",AUXBASIS_HF="$AUXBASIS_HF",AUXBASIS_MP2="$AUXBASIS_MP2" --dependency=afterany:"$prep_job:$ccsd_prep_job" /scr/u/u3651388/smalltest/06_merge_rept_out.sh)
# train_job=$(sbatch --parsable --export=SOURCE_MKL_ROOT="$SOURCE_MKL_ROOT",SOURCE_LOC_MKL_ROOT="$SOURCE_LOC_MKL_ROOT",SOURCE_XYZ_ROOT="$SOURCE_XYZ_ROOT",UNIVERSE_START="$UNIVERSE_START",UNIVERSE_END="$UNIVERSE_END",SAMPLE_TARGET="$SAMPLE_TARGET",SAMPLE_SEED="$SAMPLE_SEED",TRAIN_TARGET="$TRAIN_TARGET" --dependency=afterany:"$merge_job" /scr/u/u3651388/smalltest/07_ml_training.sh)
train_job=$(sbatch --parsable --array=0-"$ARRAY_END" --export=SOURCE_MKL_ROOT="$SOURCE_MKL_ROOT",SOURCE_LOC_MKL_ROOT="$SOURCE_LOC_MKL_ROOT",SOURCE_XYZ_ROOT="$SOURCE_XYZ_ROOT",UNIVERSE_START="$UNIVERSE_START",UNIVERSE_END="$UNIVERSE_END",SAMPLE_TARGET="$SAMPLE_TARGET",SAMPLE_SEED="$SAMPLE_SEED",TRAIN_TARGET="$TRAIN_TARGET",ARRAY_END="$ARRAY_END",BASIS_TAG="$BASIS_TAG",AO_BASIS="$AO_BASIS",AUXBASIS_HF="$AUXBASIS_HF",AUXBASIS_MP2="$AUXBASIS_MP2" --dependency=afterany:"$merge_job" /scr/u/u3651388/smalltest/07_ml_training_array.sh)

echo "Computed training grid: TOTAL_DIM=$TOTAL_DIM ARRAY_END=$ARRAY_END"
echo "Submitted smalltest chain: sample=$sample_job orca=$orca_job osv=$osv_job prep=$prep_job ccsd=$ccsd_job ccsd_prep=$ccsd_prep_job merge=$merge_job train=$train_job"
# cd /scr/u/u3651388/smalltest && export UNIVERSE_START=1 UNIVERSE_END=133885 SAMPLE_TARGET=3 SAMPLE_SEED=42 TRAIN_TARGET=ccsd SOURCE_XYZ_ROOT=/scr/u/u3651388/smalltest/tmp/orca_42_3/xyz_files && bash ./02_run_osvmp2.sh