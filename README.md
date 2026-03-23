# Code and data for the project tackling cross-modal plasticity at the mesoscale within hMT+/V5 cortical layers using motion perception and VASO fmri

Title of current paper draft:

*Early blindness shifts the feedforward laminar profile of hMT+/V5 from visual to auditory motion*


Publication from this project:

- preprint: [WIP]

- peer-reviewed: [WIP]

This repository contains the code to preprocess the VASO fMRI data, compute first level GLM and run statistics to compare the layer profiles to feedforward/feeback models and other. It also includes averaged data extracted from the layers to re-run some statistics (model comparison, etc.).

See the method section of the related publications for more details regarding any step of the analyses.

## Data availability
Due to privacy and data protection regulations, raw and intermediate datasets (marked as GIN repository) are hosted on GIN and are available upon reasonable request [WIP].

Processed results from the cortical layer profiles are publicly available in:

`outputs/derivatives/lfmri_stats-layers/derivatives`

## Requirments

The following softwares/toolboxes are required to run the entire pipeline and needs to be "known" (in the path). To install these softwares find the instruction at the attached links.

| Requirements                                                    | Used version |
| --------------------------------------------------------------- | ------------ |
| [Matlab](https://www.mathworks.com/products/matlab.html)        | >=2014       |
| [SPM12](https://github.com/spm/spm12)                           | 7771         |     
| [layer-MAP](https://github.com/marcobarilari/layer-MAP)**        | 0.2.0        |
| [Nordic](https://github.com/SteenMoeller/NORDIC_Raw)            |              |
| [AFNI](https://afni.nimh.nih.gov/)                              | 24.0.16      |
| [LayNii](https://github.com/layerfMRI/LAYNII)                   | 2.6.0        |
| [ANTs](https://github.com/antsx/ants)                           | 2.6.2        |
| [R](https://www.r-project.org/)                                 | 4.4.2        |

** Installed as a submodule in this repository at `code/lib`

## Analyses pipeline

Refere to the Method section of the paper for further details.

1. VASO and BOLD preprocessing (data available on GIN-node not publucly available)

- `code/src/run_01_preproc.sh`

2. VASO and BOLD first level GLM (data available on GIN-node not publucly available)

- `code/src/run_02_stats_first_level.sh`

3. Preprare the fROIs from the functional localizer (1.6 mm isotropic) to be aligned with the EPI space of the VASO and BOLD space (data available on GIN-node not publucly available)

- `code/src/run_03_warp_masksAndLayersToEPI.sh`

4. and 5. Extract the GLM statistical values from each layer in all the subjects and store it in separate files. Then merge them in a unique table (data available on GIN-node not publucly available)

- `code/src/run_04_get_glm_from_layers.sh`
- `code/src/run_05_make_layer_profile_table.R`

6. Plot the layer profiles, in the script choose the number of layer, resutls and group and modality. (data publicly available)

- `code/src/run_06_plot_layer_profile.R`

7. Run model permutation test (data publicly available)

- `code/src/run_07_stats_models_permutation.R`

8. Run "activity higher than baseline" statistical test (data publicly available)

- `code/src/run_08_stats_layers_activity_ttest.R`

9. EXTRAS: cortical thicknes tests and demographics statistics (data available on GIN-node not publucly available)

- `code/src/run_extra_get_cortical_thickness.sh` 
- `code/src/run_extra_plot_cortical_thickness.R`
- `code/src/run_extra_stats_demographic.R`
- `code/src/run_extra_stats_task_performance.R`