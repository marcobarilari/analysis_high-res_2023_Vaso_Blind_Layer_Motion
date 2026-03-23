#!/usr/bin/env bash

# Marco Barilari

## This script takes thickness maps from LAYNII LN2_LAYERS, ROIs generated from the motion localizers (hMT+/V5)
# to get averaged cortical thickness and save it into text logfiles.
#
# Input:
# - subject ID
#
# Output:
# - text logfiles with cortical thickness mean / sd / nb of samples per each ROI

set -e 

## Set paths
script_dir=$(dirname "$(realpath "$0")")
root_dir=$(realpath "$script_dir/../../..")
input_dir=$root_dir/inputs
output_dir=$root_dir/outputs/derivatives

layer_dir=$input_dir/blam_anat_lfmri-layers
roi_dir=$output_dir/lfmri-roi
corticalThick_dir=$output_dir/lfmri-correlation-myelin-ct-beta

# Get the inputs
sub_id=$1

## Set variables
#Roi labels (bids entities)
roi_labels=('rightAudMTP' 'rightVisMTP')
# roi_labels=('rightVisMTP')
# roi_labels=rightAudMTP
# roi_labels=rightVisMTP

## EXTRACT CORTICAL THICKNESS ACROSS ROIs
#
# In order to extract T1 across layers you need to intersect each roi with layers by multiplying them
# Then you need to extract ROI data into a logfile

# Prepare output dir, -p prevents errors if the dir is already present!
mkdir -p $corticalThick_dir/sub-${sub_id}

# Define th T1 map filename since it will be used multiple times
cort_thick_map_filename=${layer_dir}/sub-${sub_id}/sub-${sub_id}_space-ANAT_desc-11layersCleanEVCvOTC_thickness.nii.gz

for iRoi in "${!roi_labels[@]}"; do

    roi=${roi_labels[$iRoi]}

    if [[ ${roi_labels[$iRoi]} == "rightVisMTP" ]]; then
        
        taskID=visualLocalizer

    else
        taskID=auditoryLocalizer
    
    fi


# Use find with -exec to handle the file
roi_filename=$(find "$roi_dir/sub-${sub_id}" -type f -name "*${taskID}*individualSes01_desc*${roi}_mask.nii.gz" -exec echo {} \;)

# Debugging: Print the file path
echo "Debug: ROI filename = $roi_filename"

# Check if the file exists
if [[ -f "$roi_filename" ]]; then
    echo "File exists: $roi_filename"
else
    echo "Error: File does not exist: $roi_filename"
    # exit 1
fi

    # Check if the file was found
    if [[ -f $roi_filename ]]; then

        roi_filename_highres=$(find $roi_dir/sub-${sub_id} -type f -name "*${taskID}*individualSes01*res-0p25*${roi}*mask.nii.gz")

        if [[ -z $roi_filename_highres ]]; then

            echo -e "\n\n upsampling mask for sub-${sub_id} \n"

            roi_filename_highres=$(echo "$roi_filename" | sed 's/space-individualSes01_/space-individualSes01_res-0p25_/')

            # Upsample the mask to 0.25mm
            antsApplyTransforms \
                -i $roi_filename \
                -r $cort_thick_map_filename \
                -e 3 \
                -v 1 \
                -n NearestNeighbor \
                -o $roi_filename_highres \
                -t identity

        fi

        echo -e "\n++++++++++ Extracting cortical thickness data from: \n $roi_filename_highres \n"
        
        # Where to store the output 
        cort_thick_logfile=$corticalThick_dir/sub-${sub_id}/sub-${sub_id}_ses-avg_res-0p25_space-individual_label-${roi}_desc-corticalThickness.txt

        3dROIstats \
            -mask $roi_filename_highres \
            -1DRformat \
            -quiet \
            -nzmean \
            $cort_thick_map_filename \
            > $cort_thick_logfile

        # Extract standard deviation of T1 relaxation
        3dROIstats \
            -mask $roi_filename_highres \
            -1DRformat \
            -quiet \
            -sigma \
            $cort_thick_map_filename \
            >> $cort_thick_logfile

        # Extract number of voxels from which the mean and sd were computed
        3dROIstats \
            -mask $roi_filename_highres \
            -1DRformat \
            -quiet \
            -nzvoxels \
            $cort_thick_map_filename \
            >> $cort_thick_logfile

        fi

done

echo -e "\n SUCCESSFULLY EXTRACTED CORTICAL THICKNESS FOR sub-${sub_id} \n"
