#!/bin/bash

set -e

# Adapted from https://github.com/layerfMRI/repository/blob/master/moco/forcomparison/mask_generation.sh
# By Renzo Huber
# Edited by Marco Barilari 2024

# Create weight, essentially an "inner" block (smoothed at the
# boundary) to remove influence of differing FOV coverage

subID=$1
sesID=$2
taskID=$3
output_dir=$4

cnt=1

echo -e "\n ≡≡≡ MOTION CORRECTION \n"

for filename in ${output_dir}/*_boldcbv.nii.gz; do

    echo -e "\n ≡≡≡ creating mask for:" "${filename} \n"

    mask_name="${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-0${cnt}_space-epi_desc-brainMask_mask.nii.gz"
     
    # Check if mask already exists, if not create it
    if [ -f "${mask_name}" ]; then
        echo -e "\n Mask already exists: ${mask_name}\n"
        cnt=$(($cnt+1))
        continue
    fi

    weighted_gauss_name="${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-0${cnt}_space-epi_desc-weightedGauss_mask.nii.gz"

    3dAutomask \
        -prefix ${mask_name} \
        -peels 3 \
        -dilate 2 \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-0${cnt}_boldcbv.nii.gz \
        -overwrite

    3dZeropad \
        -A -4 -P -4 -I -4 -S -4 -R -4 -L -4 \
        -prefix ${output_dir}/_tmp_AAA.nii.gz \
        ${mask_name} \
        -overwrite

    3dcalc \
        -a ${output_dir}/_tmp_AAA.nii.gz \
        -expr '100*a' \
        -prefix ${output_dir}/_tmp_BBB.nii.gz \
        -datum short \
        -overwrite

    3dZeropad \
        -master ${mask_name} \
        -prefix ${output_dir}/_tmp_CCC.nii.gz \
        ${output_dir}/_tmp_BBB.nii.gz \
        -overwrite

    3dmerge \
        -1blur_sigma 3 \
        -prefix ${weighted_gauss_name} \
        ${output_dir}/_tmp_CCC.nii.gz \
        -overwrite

    rm ${output_dir}/*_tmp_*

    # optional: fixing oblique header and removing outer slice 
    3dcalc \
        -a ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-0${cnt}_boldcbv.nii.gz \
        -b ${weighted_gauss_name} \
        -expr 'step(0*a+b-55)' \
        -prefix ${mask_name} \
        -overwrite

    cnt=$(($cnt+1))

done