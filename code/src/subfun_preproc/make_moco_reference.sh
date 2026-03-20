#!/bin/bash

# stop on first error
set -e

subID=$1
sesID=$2
taskID=$3
nordic=$4
output_dir=$5

echo -e "\n ≡≡≡ Creating reference image \n"

run1_nulled=$output_dir/sub-${subID}_ses-${sesID}_task-${taskID}_run-01_label-nordicDenoised_nulled.nii.gz
run1_notnulled=$output_dir/sub-${subID}_ses-${sesID}_task-${taskID}_run-01_label-nordicDenoised_notnulled.nii.gz

if [[ $nordic -eq 0 ]]; then

    run1_nulled=$output_dir/sub-${subID}_ses-${sesID}_task-${taskID}_run-01_nulled.nii.gz
    run1_notnulled=$output_dir/sub-${subID}_ses-${sesID}_task-${taskID}_run-01_notnulled.nii.gz

fi

# Check if the input files exist
if [ ! -f "$run1_nulled" ]; then
    echo "Error: Nulled run file does not exist: $run1_nulled"
    exit 1
fi
if [ ! -f "$run1_notnulled" ]; then
    echo "Error: Notnulled run file does not exist: $run1_notnulled"
    exit 1
fi

# create the refence (mean) for run-01 nulled
nulled_reference_filename=$(echo "$run1_nulled" | sed 's/label-nordicDenoised/label-nordicDenoised_desc-mocoReference/')

if [[ $nordic -eq 0 ]]; then
    nulled_reference_filename=$(echo "$run1_nulled" | sed 's/run-01/run-01_desc-mocoReference/')
fi

if [ ! -f "${nulled_reference_filename}" ]; then

3dTstat \
    -prefix ${nulled_reference_filename} \
    $run1_nulled'[3..5]' \
    -overwrite

else 

    echo -e "\n Reference for nulled already exists: ${nulled_reference_filename}\n"

fi

# create the refence for run-01 notnulled
notnulled_reference_filename=$(echo "$run1_notnulled" | sed 's/label-nordicDenoised/label-nordicDenoised_desc-mocoReference/')

if [[ $nordic -eq 0 ]]; then
    notnulled_reference_filename=$(echo "$run1_notnulled" | sed 's/run-01/run-01_desc-mocoReference/')
fi

if [ ! -f "${notnulled_reference_filename}" ]; then

3dTstat \
    -prefix ${notnulled_reference_filename} \
    $run1_notnulled'[0..3]' \
    -overwrite

else

    echo -e "\n Reference for notnulled already exists: ${notnulled_reference_filename}\n"

fi