# SCRIPT TO RUN THE FIRST LEVEL "WHOLE RESTRICTED BRAIN" PIPELINE FOR FUNCTIONAL RUNS OF VISUAL AND 
# AUDITIROY MOTION ACQUIRED WITH VASO SEQUENCE
# 
# It works with bids-like vaso functional data
#
# How to run from within the code/src directory:
# bash run_stats.sh <subID> <taskID>
#
# It gets as input:
# - subject ID
# - task ID (bimodalMotionVis / bimodalMotionAud) 

set -e

# === Configure paths
# get the root dir, this works only if the scripot is runt `bash path/to/run_preproc.sh` 
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
root_dir="$(cd "$SCRIPT_DIR/../.." >/dev/null 2>&1 && pwd)"

raw_dir=$root_dir/inputs/raw
derivatives_dir=$root_dir/outputs/derivatives
code_dir=$root_dir/code

# === cofigure code
# linux
# matlabpath=/usr/local/MATLAB/R2018a/bin/matlab
# mac
matlabpath=/Applications/MATLAB_R2024a.app/bin/matlab

find $root_dir/code/src/lfmri-stats/*_* -name '*.sh' -exec chmod u+x {} \;

# add the toolbox to the path
export PATH=$PATH:$root_dir/code/src/lfmri-stats
export PATH=$PATH:$(find $root_dir/code/src/lfmri-stats/*_* -maxdepth 1 -type d | paste -sd ":" -)

# === Select what to run
REFORMAT_EVENTS_LOFILES=1
CONVERT_LOGFILES_BIDSTOSPM=1
CONVERT_CONFOUNDS_AFNITOSPM=1
GLM_FIRSTLEVEL_AVERAGE_SMTH_0=1
# === 

subID=$1
sesID=02
taskID=$2 # bimodalMotionAud bimodalMotionVis

output_dir=$derivatives_dir/lfmri-stats_task-${taskID}/sub-${subID}

# This section gets the events file form the raw folder, copied the to the derivative folder and reformats it 
# from trial to block level (for the first level GLM)

if [ $REFORMAT_EVENTS_LOFILES -eq 1 ]; then

    Rscript $code_dir/src/lfmri-stats/5_glm/reformatEvents_trialsToBlocs.R \
        $subID \
        $taskID \
        $raw_dir \
        $output_dir

fi

nordic=1

# This section converts the events files from bids format to spm format (for the first level GLM)

if [ $CONVERT_LOGFILES_BIDSTOSPM -eq 1 ]; then

    $matlabpath -nodisplay -nosplash -nodesktop \
        -r "subID='$subID'; \
        taskID='$taskID'; \
        stats_dir='$output_dir'; \
        addpath(fullfile('$code_dir', 'src', 'lfmri-stats', '5_glm')); \
        convert_events_bidsTospm(subID, taskID, stats_dir); \
        exit"

fi

# This section runs the first level GLM on the average functional runs (average across the 4 runs of each subject) 
# with a smoothing kernel of 0mm, and saves the outputs in `outputs/derivatives/lfmri-stats_task*/sub-*/ses-02/func`

TR=3.83
runType=average

if [ $GLM_FIRSTLEVEL_AVERAGE_SMTH_0 -eq 1 ]; then

    smth=0
    smthType='none' # 'whole' 'withinLayers' 'none'

    contrast=nulled

    $matlabpath -nodisplay -nosplash -nodesktop \
        -r "subID='$subID'; \
        taskID='$taskID'; \
        contrast='$contrast'; \
        runType='$runType'; \
        nordic=$nordic; \
        TR=$TR; \
        smth=$smth; \
        smthType='$smthType'; \
        derivatives_dir='$derivatives_dir'; \
        addpath(fullfile('$code_dir', 'src', 'lfmri-stats', '5_glm')); \
        stats_firstLv(subID, taskID, contrast, runType, nordic, TR, smth, smthType, derivatives_dir); \
        exit"

    contrast=notnulled

    $matlabpath -nodisplay -nosplash -nodesktop \
        -r "subID='$subID'; \
        taskID='$taskID'; \
        contrast='$contrast'; \
        runType='$runType'; \
        nordic=$nordic; \
        TR=$TR; \
        smth=$smth; \
        smthType='$smthType'; \
        derivatives_dir='$derivatives_dir'; \
        addpath(fullfile('$code_dir', 'src', 'lfmri-stats', '5_glm')); \
        stats_firstLv(subID, taskID, contrast, runType, nordic, TR, smth, smthType, derivatives_dir); \
        exit"

fi