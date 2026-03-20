# SCRIPT TO RUN THE PREPROCESSING PIPELINE FOR FUNCTIONAL RUNS OF VISUAL AND AUDITIROY MOTION 
# ACQUIRED WITH VASO SEQUENCE
# 
# It works with bids-like vaso functional data (raw data suffix `*_boldcbv.nii.gz`)
#
# How to run from within the code/src directory:
# bash run_preproc.sh <subID> <taskID> <mocoRefID
#
# It gets as input:
# - subject ID
# - task ID (bimodalMotionVis / bimodalMotionAud) 
# - the reference for motion correction (Vis / Aud, depending whether the first run acquired was visual or auditory)
#
# moco ref:
# - Blind Group: always Aud
# - Sighted Group: depends on the first run acquired (Vis or Aud):
#
# | subID | ref |
# | SC01  | Aud |
# | SC02  | Aud |
# | SC03  | Aud |
# | SC04  | Vis |
# | SC07  | Vis |
# | SC08  | Vis |
# | SC09  | Aud |
# | SC10  | Aud |
# | SC11  | Vis |
# | SC12  | Vis |
# | SC13  | Vis |
# | SC14  | Aud | 


set -e

# === Configure paths
# get the root dir, this works only if the scripot is runt `bash path/to/run_preproc.sh` 
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
root_dir="$(cd "$SCRIPT_DIR/../.." >/dev/null 2>&1 && pwd)"

raw_dir=$root_dir/inputs/raw
derivatives_dir=$root_dir/outputs/derivatives_ghrelease
code_dir=$root_dir/code

# === Cofigure code (for a mac computer)
# linux
# matlabpath=/usr/local/MATLAB/R2018a/bin/matlab
# mac
matlabpath=/Applications/MATLAB_R2024a.app/bin/matlab

find $root_dir/code/src/lfmri-preproc/*_* -name '*.sh' -exec chmod u+x {} \;

# add the toolbox to the path
export PATH=$PATH:$root_dir/code/src/lfmri-preproc
export PATH=$PATH:$(find $root_dir/code/src/lfmri-preproc/*_* -maxdepth 1 -type d | paste -sd ":" -)

# === Select what to run
IMPORT_PREPARE_RAW_DATA=1
NORDIC_DENOISING=1
MOCO_RUNS=1
BOCO_AVERAGED_RUNS=1
# === 
 
subID=$1
sesID=02
taskID=$2      # bimodalMotionVis / bimodalMotionAud
mocoRefID=$3   # Vis / Aud
nordic=1

output_dir=$derivatives_dir/lfmri-preproc_task-${taskID}/sub-${subID}/ses-${sesID}/func
nb_dummies=4

if [ $IMPORT_PREPARE_RAW_DATA -eq 1 ]; then

    # This module copies the events files if present and the raw files into `outputs/derivatives/lfmri-preproc_task*` and 
    #unzip the nifti files
    import_raw.sh \
        $subID \
        $sesID \
        $taskID \
        $raw_dir \
        $output_dir

    # This module separates the *boldcbv.nii.gz files into *nulled.nii and *notnulled.nii files and removes the dummies (first 4 volumes)
    separate_nulled_notnulled.sh \
        $subID \
        $sesID \
        $taskID \
        $nb_dummies \
        $output_dir

fi

dataDir=$output_dir

if [ $NORDIC_DENOISING -eq 1 ] && [ $nordic -eq 1 ]; then

    # This section runs the nordic denoising on the nulled and notnulled files separately, and saves the outputs 
    # with the suffix `*_label-nordicDenoised.nii.gz`
    $matlabpath -nodisplay -nosplash -nodesktop \
        -r "dataDir='$dataDir'; \
        addpath(fullfile('$code_dir', 'src', 'lfmri-preproc', '1_nordic')); \
        denoise_nordic(dataDir); \
        exit"

fi

output_dir=$derivatives_dir/lfmri-preproc_task-${taskID}/sub-${subID}/ses-${sesID}/func

# Motion correction

if [ $MOCO_RUNS -eq 1 ]; then

    # This module creates. mask which is used for motion correction reference estimation, useful to let the realignemnt algorithm 
    # focus to only the brain
    create_moma.sh \
        $subID \
        $sesID \
        $taskID \
        $output_dir

    # This module creates the motion correction reference by averaging the first 4 volumes of the first run, and applying 
    # a weighted Gaussian blur to it. The weighted Gaussian blur is used to give more weight to the center of the brain and less weight to the edges (
    make_moco_reference.sh \
        $subID \
        $sesID \
        $taskID \
        $nordic \
        $output_dir

    # nulled reference for motion correction (moco)
    n_reference=$derivatives_dir/lfmri-preproc_task-bimodalMotion${mocoRefID}/sub-${subID}/ses-${sesID}/func/sub-${subID}_ses-${sesID}_task-bimodalMotion${mocoRefID}_run-01_label-nordicDenoised_desc-mocoReference_nulled.nii.gz
    
    # notnulled reference for motion correction (moco)
    nn_reference=$derivatives_dir/lfmri-preproc_task-bimodalMotion${mocoRefID}/sub-${subID}/ses-${sesID}/func/sub-${subID}_ses-${sesID}_task-bimodalMotion${mocoRefID}_run-01_label-nordicDenoised_desc-mocoReference_notnulled.nii.gz
    
    if [[ $nordic -eq 0 ]]; then
        n_reference=$derivatives_dir/lfmri-preproc_task-bimodalMotion${mocoRefID}/sub-${subID}/ses-${sesID}/func/sub-${subID}_ses-${sesID}_task-bimodalMotion${mocoRefID}_run-01_desc-mocoReference_nulled.nii.gz
        nn_reference=$derivatives_dir/lfmri-preproc_task-bimodalMotion${mocoRefID}/sub-${subID}/ses-${sesID}/func/sub-${subID}_ses-${sesID}_task-bimodalMotion${mocoRefID}_run-01_desc-mocoReference_notnulled.nii.gz
    fi

    data_dir=$derivatives_dir/lfmri-preproc_task-${taskID}/sub-${subID}/ses-${sesID}/func

    moco.sh \
        $subID \
        $sesID \
        $taskID \
        $nordic \
        $n_reference \
        $nn_reference \
        $data_dir

    $matlabpath -nodisplay -nosplash -nodesktop \
        -r "subID='$subID'; \
        taskID='$taskID'; \
        derivatives_dir='$derivatives_dir'; \
        addpath(fullfile('$code_dir', 'src', 'lfmri-preproc', '2_moco')); \
        convert_confounds_afniToSpm(subID, taskID, derivatives_dir); \
        exit"

    # Plots motion parameters
    Rscript $code_dir/src/lfmri-preproc/2_moco/plot_motion_parameters.R \
        $derivatives_dir/lfmri-preproc_task-${taskID}/sub-${subID}/ses-${sesID}/func \
        $nordic

fi

output_dir=$derivatives_dir/lfmri-preproc_task-${taskID}/sub-${subID}/ses-${sesID}/func

if [ $BOCO_AVERAGED_RUNS -eq 1 ]; then

    boco_average_runs.sh \
        $subID \
        $sesID \
        $taskID \
        $nordic \
        $output_dir

fi
