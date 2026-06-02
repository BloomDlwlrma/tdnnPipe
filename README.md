# tdnnPipe

`tdnnPipe/` is a thin orchestration layer for a reproducible 10,000-molecule run.
It does not add new scientific logic. It wires the existing folders together:

- `osv_mp2_ml_gen/orca2pyscf` for ORCA to PySCF conversion
- `osv_mp2_ml_gen/work` for OSV feature and pair-energy generation
- `REPT-dNN` for descriptor generation

## Files

- `00_sample_ids.sh` samples a reproducible ID list.
- `01_run_orca2pyscf.sh` generates `.chk` files and stages only those into `smalltest/stage/orca/`.
- `02_run_osvmp2.sh` generates raw `ml_features.hdf5` and `pair_energy.hdf5` from the staged `.chk` files.
- `03_run_prepare_des.sh` generates descriptors and split pair-energy outputs directly from the raw HDF5 files.
- `04_run_osvccsd.sh` consumes staged ORCA `.out` files and generates `pair_energy_osvccsd.hdf5` plus `pair_energy_osvccsdt.hdf5`.
- `05_run_prepare_des_ccsd.sh` reuses the upstream CCSD splitter to produce CCSD pair-energy splits for REPT-dNN.
- `run_pipeline.sh` calls the full workflow in order, with a CCSD branch after the MP2 feature step.

All of the shell entrypoints are now Slurm-ready and can be submitted with `sbatch`.

## Required inputs

All scripts expect these environment variables when relevant:

- `SOURCE_MKL_ROOT`
- `SOURCE_LOC_MKL_ROOT`
- `SOURCE_XYZ_ROOT`
- `MOKIT_BIN`
- `UNIVERSE_START`
- `UNIVERSE_END`

The pipeline stops after descriptor generation. It does not run model training, test-subset creation, or QM9 reaction scripts.

## Slurm Usage

Submit the full chain with:

```bash
bash /scr/u/u3651388/smalltest/run_pipeline.sh
```

Or submit one stage directly, for example:

```bash
sbatch /scr/u/u3651388/smalltest/01_run_orca2pyscf.sh
export UNIVERSE_START=1 UNIVERSE_END=133885 SAMPLE_TARGET=3 SAMPLE_SEED=42 TRAIN_TARGET=ccsd SOURCE_XYZ_ROOT=/scr/u/u3651388/smalltest/tmp/orca_42_3/xyz_files && sbatch ./02_run_osvmp2.sh
```

## Output layout

The pipeline writes under `/scr/u/u3651388/smalltest`:

- `ids/` for sampled IDs
- `stage/orca/` for staged `.chk` files only
- `stage/orca_out/` for staged ORCA `.out` files used by the CCSD branch
- `stage/osv/raw_osvmp2_631gss/` for raw OSV features and pair energies
- `stage/osv/raw_osvccsd_631gss/` for raw OSVCCSD and OSVCCSDT pair energies
- `rept_out/` for descriptor outputs and split pair-energy outputs

Log files are written under `/scr/u/u3651388/smalltest/logs`.

## Notes

- The ORCA source trees must contain files named by QM9 molecule ID, such as `dsgdb9nsd_000001.xyz`, matching `.mkl` and `_loc.mkl` files.
- `01_run_orca2pyscf.sh` uses a temporary workspace for the ORCA inputs and stages only the produced `.chk` files into `stage/orca/`.
- `02_run_osvmp2.sh` runs in flat-input mode, so the staged `.chk` files do not need chunk directories.
- The CCSD branch reuses the staged ORCA `.out` files from `stage/orca_out/` and the MP2-generated `ml_features.hdf5` as metadata.
