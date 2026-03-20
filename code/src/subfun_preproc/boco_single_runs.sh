#!/bin/bash

# Adapted from https://github.com/layerfMRI/repository/blob/master/boco-${run_id}-runs_cbvbold.sh
# Credit: Renzo Huber NIH, Marco Barilari UCLouain
#
# Scipt actions:
# (1) xxx
# (2) xxx
# (3) xxx

# stop on first error
set -e

# set some subject spefici info to query the data
subID=$1

sesID=$2
taskID=$3
nordic=$4
output_dir=$5

mkdir -p ${output_dir}

# # print the outpout of this script into a logfile.txt file
# if [ -z "$SCRIPT" ]
# then 

#     var=`date +"%FORMAT_STRING"`
#     now=`date +"%Y%m%d%H%M%S"`
#     /usr/bin/script ${output_dir}/boco-${run_id}-runs_${nordic_tag}/sub-${subID}_boco-single-runs_logfile_${now}.txt /bin/bash -c "$0 $*"
#     exit 0

# fi

echo -e "\n ≡≡≡ BOLD CORRECTION \n"

## ${run_id} RUNS
# In case you have mutiple runs with identical taks timing, you can ${run_id} them here. 


# Nulled

label_pattern="label-nordicDenoised_"
filenames_moco_nulled=($(find ${output_dir} -name "sub*_run-*nordicDenoised_desc-moco_nulled.nii.gz" ! -name "*average*" | sort -V))


if [[ $nordic -eq 0 ]]; then
    
    label_pattern=""
    filenames_moco_nulled=($(find ${output_dir} -name "sub*_run-*_desc-moco_nulled.nii.gz" ! -name "*nordicDenoised*" ! -name "*average*" | sort -V))
fi

echo -e "\n Working on these nulled files: \n"
for filename in ${filenames_moco_nulled[@]}; do 
    echo $filename
done


# Not Nulled
filename_moco_notnulled=($(find ${output_dir} -name "sub*_run-*nordicDenoised_desc-moco_notnulled.nii.gz"  ! -name "*average*" | sort -V))

# if [[ $nordic -eq 0 ]]; then

#     filename_moco_notnulled=($(find ${output_dir} -name "sub*_run-*_desc-moco_notnulled.nii.gz" ! -name "*nordicDenoised*" | sort -V))

# fi

echo -e "\n Working on these notnulled files: \n"
for filename in ${filename_moco_notnulled[@]}; do 
    echo $filename
done

## MAKE T1w
# create T1_weighted from combination

# Loop through the files using an index
for (( idxFile=0; idxFile<${#filenames_moco_nulled[@]}; idxFile++ )); do

    # !!!! NB this for loop indexing on a linux machine (lanMonster) works only if run from `run_preproc.sh` script 
    # (as it should be run) and not from the terminal

    filename_nulled=${filenames_moco_nulled[$((idxFile))]}
    filename_notnulled=${filename_moco_notnulled[$((idxFile))]}

    run_id=$(echo "$filename_nulled" | sed -n 's/.*_run-\([0-9]*\)_.*\.nii\.gz/\1/p')

    echo -e "\nProcessing run $run_id: $filename_nulled"
    echo -e "Processing run $run_id: $filename_notnulled"
    # Add your processing commands here

    echo -e "\n ≡≡≡ Make T1w \n"

    3dTcat \
        -prefix ${output_dir}/combined.nii.gz \
        -overwrite \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-moco_notnulled.nii.gz \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-moco_nulled.nii.gz

    3dTstat \
        -cvarinv \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_space-epi_acq-vaso_${label_pattern}T1w.nii.gz \
        -overwrite \
        ${output_dir}/combined.nii.gz 

    rm ${output_dir}/combined.nii.gz

    mkdir -p ${output_dir}/../anat

    mv \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_space-epi_acq-vaso_${label_pattern}T1w.nii.gz \
        ${output_dir}/../anat

    ## Make mean of fuctional images
    echo -e "\n ≡≡≡ Make mean func image \n"

    # mean images
    3dTstat \
        -mean \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mean_nulled.nii.gz \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-moco_nulled.nii.gz \
        -overwrite

    3dTstat \
        -mean \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mean_notnulled.nii.gz \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-moco_notnulled.nii.gz \
        -overwrite
        
    3dcalc \
        -a ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mean_nulled.nii.gz \
        -b ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mean_notnulled.nii.gz \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_space-epi_acq-vaso_${label_pattern}desc-T1weighted1_T1w.nii.gz \
        -expr 'within(((a-b)/(a+b)+1),0,1.2)*(a-b)/(a+b)' \
        -overwrite

    mv \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_space-epi_acq-vaso_${label_pattern}desc-T1weighted1_T1w.nii.gz \
        ${output_dir}/../anat

    ## upsample in time for BOCO
    echo -e "\n ≡≡≡ Upsample in time \n"

    3dUpsample \
        -overwrite \
        -datum short \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_nulled.nii.gz \
        -n 2 \
        -input ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-moco_nulled.nii.gz

    3dUpsample \
        -overwrite \
        -datum short \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_notnulled.nii.gz \
        -n 2 \
        -input ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-moco_notnulled.nii.gz

    # remove Shift BOLD so that it matches the timing with VASO 
    NumVol=`3dinfo -nv ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_notnulled.nii.gz`

    # echo $NumVol

    3dTcat \
        -prefix \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_notnulled.nii.gz \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_notnulled.nii.gz'[0]' \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_notnulled.nii.gz'[0..'`expr $NumVol - 2`']' \
        -overwrite

    ## perform BOCO with VASO image first
    echo -e "\n ≡≡≡ Perform BOCO for nulled image first\n"

    LN_BOCO \
        -Nulled ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_nulled.nii.gz \
        -BOLD ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_notnulled.nii.gz \
        -output ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-bocoTimeUpsampled_nulled.nii.gz

    3dcopy \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-bocoTimeUpsampled_nulled_VASO_LN.nii.gz \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-bocoTimeUpsampled_nulled.nii.gz \
        -overwrite

    rm ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-bocoTimeUpsampled_nulled_VASO_LN.nii.gz

    ## perform quality stats
    echo -e "\n ≡≡≡ Perform quality stats\n"

    # Not Nulled
    3dTstat \
        -overwrite \
        -mean \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-meanTimeUpsampled_notnulled.nii.gz \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_notnulled.nii.gz'[1..$]'

    3dTstat \
        -overwrite \
        -cvarinv \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-tSNRTimeUpsampled_notnulled.nii.gz \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_notnulled.nii.gz'[1..$]'

    # Nulled
    3dTstat \
        -overwrite \
        -mean \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-meanTimeUpsampled_nulled.nii.gz \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-bocoTimeUpsampled_nulled.nii.gz'[1..$]'

    3dTstat \
        -overwrite \
        -cvarinv \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-tSNRTimeUpsampled_nulled.nii.gz \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-bocoTimeUpsampled_nulled.nii.gz'[1..$]'

    # adjust TR in header

    echo -e "\n ≡≡≡ Adjust TR in the header and save final preproc files ready for stats\n"

    3drefit \
        -TR 1.9 \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mocoTimeUpsampled_notnulled.nii.gz

    3drefit \
        -TR 1.9 \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-bocoTimeUpsampled_nulled.nii.gz

    # downsample VASO in time and adjust TR in header (3 in original script)
    3dcalc \
        -a ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-bocoTimeUpsampled_nulled.nii.gz'[0..$(2)]' \
        -expr 'a' \
        -prefix ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-preproc_nulled.nii.gz \
        -overwrite

    3dcopy \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-moco_notnulled.nii.gz \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-preproc_notnulled.nii.gz \
        -overwrite

    3drefit \
        -TR 2.26 \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-preproc_nulled.nii.gz

    3drefit \
        -TR 2.26 \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-preproc_notnulled.nii.gz

    # denoising of T1 outside

    echo -e "\n ≡≡≡ Clean a bit more the T1w images made from func images\n"

    LN_MP2RAGE_DNOISE \
        -INV1 ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mean_nulled.nii.gz \
        -INV2 ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mean_notnulled.nii.gz \
        -UNI ${output_dir}/../anat/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_space-epi_acq-vaso_${label_pattern}T1w.nii.gz \
        -beta 5

    newfilename=$(echo "${output_dir}/../anat/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_space-epi_acq-vaso_${label_pattern}T1w_border_enhance.nii.gz" | sed 's/_T1w_border_enhance/_desc-borderEnhance_T1w/')

    mv \
        ${output_dir}/../anat/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_space-epi_acq-vaso_${label_pattern}T1w_border_enhance.nii.gz \
        $newfilename

    newfilename=$(echo "${output_dir}/../anat/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_space-epi_acq-vaso_${label_pattern}T1w_denoised.nii.gz" | sed 's/_T1w_denoised/_desc-denoised_T1w/')

    mv \
        ${output_dir}/../anat/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_space-epi_acq-vaso_${label_pattern}T1w_denoised.nii.gz \
        $newfilename

    LN_MP2RAGE_DNOISE \
        -INV1 ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mean_nulled.nii.gz \
        -INV2 ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-mean_notnulled.nii.gz \
        -UNI ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-meanTimeUpsampled_nulled.nii.gz \
        -beta 1.5

    newfilename=$(echo "${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-meanTimeUpsampled_nulled_border_enhance.nii.gz" | sed 's/_desc-meanTimeUpsampled_nulled_border_enhance/_desc-meanTimeUpsampledBorderEnhance_nulled/')

    mv \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-meanTimeUpsampled_nulled_border_enhance.nii.gz \
        $newfilename

    newfilename=$(echo "${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-meanTimeUpsampled_nulled_denoised.nii.gz" | sed 's/_desc-meanTimeUpsampled_nulled_denoised/_desc-meanTimeUpsampledDenoised_nulled/')

    mv \
        ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-meanTimeUpsampled_nulled_denoised.nii.gz \
        $newfilename

    # more stats

    echo -e "\n ≡≡≡ QM with LAYNII\n"

    LN_SKEW \
        -input ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-preproc_notnulled.nii.gz

    filenames_QMlaynni_notnulled=($(find ${output_dir} -name "*preproc_notnulled_*"))

    for filename in ${filenames_QMlaynni_notnulled[@]}; do 

        echo -e "\n renaming $filename"
        
        qm_label=$(echo "$filename" | awk -F 'notnulled_' '{print $2}' | awk -F'.nii.gz' '{print $1}')

        if [[ $qm_label == "local_gradient" ]]; then
        
            qm_label_adjusted="localGradient"
            newfilename=$(echo $filename | sed "s/_desc-preproc_notnulled_${qm_label}/_desc-${qm_label_adjusted}_notnulled/")
        
        elif [[ $qm_label == "overall_correl" ]]; then 

            qm_label_adjusted="overallCorrelation"
            newfilename=$(echo $filename | sed "s/_desc-preproc_notnulled_${qm_label}/_desc-${qm_label_adjusted}_notnulled/")

        else

            newfilename=$(echo $filename | sed "s/_desc-preproc_notnulled_${qm_label}/_desc-${qm_label}_notnulled/")

        fi

        echo -e " to       $newfilename"

        mv \
            $filename \
            $newfilename

    done


    LN_SKEW \
        -input ${output_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_run-${run_id}_${label_pattern}desc-preproc_nulled.nii.gz

    filenames_QMlaynni_notnulled=($(find ${output_dir} -name "*preproc_nulled_*"))

    for filename in ${filenames_QMlaynni_notnulled[@]}; do 

        echo -e "\n renaming $filename"
        
        qm_label=$(echo "$filename" | awk -F 'nulled_' '{print $2}' | awk -F'.nii.gz' '{print $1}')

        if [[ $qm_label == "local_gradient" ]]; then
        
            qm_label_adjusted="localGradient"
            newfilename=$(echo $filename | sed "s/_desc-preproc_nulled_${qm_label}/_desc-${qm_label_adjusted}_nulled/")
        
        elif [[ $qm_label == "overall_correl" ]]; then 

            qm_label_adjusted="overallCorrelation"
            newfilename=$(echo $filename | sed "s/_desc-preproc_nulled_${qm_label}/_desc-${qm_label_adjusted}_nulled/")

        else

            newfilename=$(echo $filename | sed "s/_desc-preproc_nulled_${qm_label}/_desc-${qm_label}_nulled/")

        fi

        echo -e " to       $newfilename"

        mv \
            $filename \
            $newfilename

    done

done

echo "und tschuess"
