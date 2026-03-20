# SCRIPT TO UPSAMPLE GLM RESULTS AND EXTRACT LAYER PROFILES ACTIVITY
#
# It works with bids-like vaso functional data
#
# How to run from within the code/src directory:
# bash run_get_glm_from_layers.sh <subID> <taskID> <roiID>
#
# It gets as input:
# - subject ID
# - task ID (bimodalMotionVis / bimodalMotionAud)
# - roi ID (rightAudMTP rightVisMTP)

set -e

# === Configure paths
# get the root dir, this works only if the scripot is runt `bash path/to/run_preproc.sh` 
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
root_dir="$(cd "$SCRIPT_DIR/../.." >/dev/null 2>&1 && pwd)"

code_dir=$root_dir/code

raw_dir=$root_dir/inputs/raw
raw_layr_dir=${root_dir}/inputs/blam_anat_lfmri-layers
raw_roi_dir=${root_dir}/inputs/blam_localizers_bidspm-roi
raw_anat_dir=${root_dir}/inputs/blam_anat_bidspm-preproc
derivatives_dir=$root_dir/outputs/derivatives

subID=$1

taskID=$2 # bimodalMotionAud bimodalMotionVis
layer_type='equicount'
roiID=$3 #rightAudMTP rightVisMTP

# === Select what to run
UPSAMPLE_GLM=1
INTERSECT_LAYER_ROI=1
GET_LAYER_PROFILE=1
# ===

# Upsample nulled and not nulled glm results for averaged runs

if [ "$UPSAMPLE_GLM" -eq 1 ]; then

    echo -e "\n === Upsampling glm results for sub-${subID} task-${taskID}... \n"

    resampledImage=$derivatives_dir/lfmri-preproc_task-bimodalMotionAud/sub-${subID}/ses-02/anat/sub-${subID}_ses-02_task-bimodalMotionAud_run-average_space-epi_res-0p25_acq-vaso_label-nordicDenoised_T1w.nii.gz

    contrasts=("nulled" "notnulled")
    image_types=("con" "beta" "spmT")
    GLMcontrastNB=("01" "02" "03" "04" "05" "06")

    for contrast in "${contrasts[@]}"; do

        output_dir=$derivatives_dir/lfmri-stats_task-${taskID}/sub-${subID}/task-${taskID}_space-individual_desc-averageRun_acq-${contrast}_FWHM-0

        for image_type in "${image_types[@]}"; do

            for glm_contrast in "${GLMcontrastNB[@]}"; do

                image_to_resample=$derivatives_dir/lfmri-stats_task-$taskID/sub-${subID}/task-${taskID}_space-individual_desc-averageRun_acq-${contrast}_FWHM-0/${image_type}_00${glm_contrast}.nii

                output_filename=sub-${subID}_task-${taskID}_res-0p25_desc-averageRun_acq-${contrast}_FWHM-0_label-${image_type}00${glm_contrast}_${image_type}.nii

                if [ ! -f "$output_dir/$output_filename.gz" ]; then
                    echo -e "\n === Upsampling $contrast $image_type for contrast 00${glm_contrast} \n"

                    antsApplyTransforms \
                        -i $image_to_resample \
                        -r $resampledImage \
                        -e 3 \
                        -v 1 \
                        -o $output_dir/$output_filename \
                        -t identity
                else
                    echo -e "\n === File $output_filename already exists, skipping... \n"
                fi

            done
        done
    done

fi

# Get layer only within the ROI and then get the layer profile of the upsampled glm results within these layer-ROIs

if [ "$INTERSECT_LAYER_ROI" -eq 1 ]; then

    echo -e "\n === Interesecting ROI and layer mask \n"

    nb_layers=("7" "3") #("3" "7")

    layer_mask=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_space-EPISes02rightMT_desc-${nb_layers}layers_layers_${layer_type}.nii.gz

    # Populate the array using a while loop
    roi_mask_array=() # Ensure the array is empty before populating it
    while IFS= read -r line; do
        roi_mask_array+=("$line")
    done < <(find "$derivatives_dir/lfmri-roi/sub-${subID}/roi" -name "*EPISes02rightMT_label*${roiID}*.nii.gz")

    # Check if any ROI masks were found
    if [ ${#roi_mask_array[@]} -eq 0 ]; then
        echo -e "\n === No ROI masks found. Please check the search pattern and directory. === \n"
        exit 1
    fi

    echo -e "\n Found ROI mask(s):\n"
    echo -e "Number of ROI masks found: ${#roi_mask_array[@]}\n"
    for mask in "${roi_mask_array[@]}"; do
        echo -e "$mask \n"
    done

    for layer in "${nb_layers[@]}"; do

        for iMask in "${roi_mask_array[@]}"; do

            echo -e "\n === Intersecting $layer layers with $iMask \n"

            roiSMTH=$(echo $iMask | grep -oP '(?<=smth-)[^_]+')
            peakThr=$(echo $iMask | grep -oP '(?<=peakTrhs-)[^_]+')

            echo -e "\n === roiSMTH: $roiSMTH \n"
            echo -e "\n === peakThr: $peakThr \n"

            layer_mask=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_space-EPISes02rightMT_desc-${layer}layers_layers_${layer_type}.nii.gz
            output_filename=sub-${subID}_space-EPISes02rightMT_desc-${layer}layersEquicountIntersect${roiID}smth${roiSMTH}peakTrhs${peakThr}_label-${layer_type}_mask.nii.gz

            if [ ! -f $derivatives_dir/lfmri-roi/sub-${subID}/roi/$output_filename ]; then

                3dcalc \
                    -a $layer_mask \
                    -b $iMask \
                    -expr 'a*b' \
                    -prefix $derivatives_dir/lfmri-roi/sub-${subID}/roi/$output_filename \
                    -overwrite
            else
                echo -e "\n === File $output_filename already exists, skipping... \n"
            fi

        done

    done

fi

if [ "$GET_LAYER_PROFILE" -eq 1 ]; then

    echo -e "\n === Getting layer profile for sub-${subID} task-${taskID}... \n"

    contrasts=("nulled" "notnulled")
    # image_types=("con" "spmT")
    image_types=("spmT")
    GLMcontrastNB=("01" "02" "03" "04" "05" "06")
    nb_layers=("7" "3") #("3" "7")

    mkdir -p "$derivatives_dir/lfmri-stats_task-${taskID}/derivatives/sub-${subID}"
    # Populate the array using a while loop
    layerMask_array=() # Ensure the array is empty before populating it
    while IFS= read -r line; do
        layerMask_array+=("$line")
    done < <(find "$derivatives_dir/lfmri-roi/sub-${subID}" -name "*${nb_layers}layersEquicountIntersect*${roiID}_label-equicount_mask.nii.gz")

    echo -e "\n Found ROI mask(s):\n"
    echo -e "Number of ROI masks found: ${#layerMask_array[@]}\n"
    for mask in "${layerMask_array[@]}"; do
        echo -e "$mask \n"
    done

    for contrast in "${contrasts[@]}"; do

        for image_type in "${image_types[@]}"; do

            for glm_contrast in "${GLMcontrastNB[@]}"; do

                for layer in "${nb_layers[@]}"; do

                    for iMask in "${layerMask_array[@]}"; do

                        echo -e "\n === Getting layer profile for $contrast $image_type for contrast 00${glm_contrast} \n"

                        roiSMTH=$(echo $iMask | grep -oP '(?<=smth)[^peak]+')
                        peakThr=$(echo $iMask | grep -oP '(?<=peakTrhs)[^_]+')
                        layer=$(echo $iMask | grep -oP '(?<=desc-)[^layersEquicountIntersect]+')

                        echo -e "\n === roiSMTH: $roiSMTH \n"
                        echo -e "\n === peakThr: $peakThr \n"
                        echo -e "\n === layer: $layer \n"

                        layerMask=$derivatives_dir/lfmri-roi/sub-${subID}/sub-${subID}_space-EPISes02rightMT_desc-${layer}layersEquicountIntersect${roiID}_label-${layer_type}_mask.nii.gz
                        upsampled_glm_result=$derivatives_dir/lfmri-stats_task-$taskID/sub-${subID}/task-${taskID}_space-individual_desc-averageRun_acq-${contrast}_FWHM-0/sub-${subID}_task-${taskID}_res-0p25_desc-averageRun_acq-${contrast}_FWHM-0_label-${image_type}00${glm_contrast}_${image_type}.nii.gz
                        logfile=$derivatives_dir/lfmri-stats_task-${taskID}/derivatives/sub-${subID}/sub-${subID}_task-${taskID}_desc-averageRun_acq-${contrast}_FWHM-0_label-${image_type}00${glm_contrast}_roi-${layer}layersEquicountIntersect${roiID}_layer.txt

                        3dROIstats -mask $layerMask -1DRformat -quiet -nzmean $upsampled_glm_result > $logfile
                        3dROIstats -mask $layerMask -1DRformat -quiet -sigma $upsampled_glm_result >> $logfile
                        3dROIstats -mask $layerMask -1DRformat -quiet -nzvoxels $upsampled_glm_result >> $logfile

                    done

                done

            done
        done
    done

fi