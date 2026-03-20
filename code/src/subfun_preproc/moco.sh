#!/bin/bash

# Adapted from https://github.com/layerfMRI/repository/blob/master/moco/forcomparison/AFNI/AFNI_moco_cbvbold.sh
# Credit: Renzo Huber NIH, Paul Taylor NIH, Marco Barilari UCLouvain
#
# Scipt actions:
# (1) removes the nordic noise scans (assuming are 2 vols at the end)
# (2) create a "referenmce" to align to all the volumes across the runs (it is an average of the first 2 volumes 
#     of run 1, one for nulled and one for not nulled series)
# (3) align each volume to the reference (using 6 DOF)

# example in case you need to remove "not in steady state" vols aka dummies, check that file names matches

# 3dTcat \
#     -prefix $filename \
#     $filename'[2..$]' \
#     -overwrite

# stop on first error
set -e

export OMP_NUM_THREADS=3

# set some subject spefici info to query the data
subID=$1

sesID=$2

taskID=$3

nordic=$4

n_reference=$5
nn_reference=$6

data_dir=$7

# # print the outpout of this script into a logfile.txt file
# if [ -z "$SCRIPT" ]
# then 
#     var=`date +"%FORMAT_STRING"`
#     now=`date +"%Y%m%d%H%M%S"`
#     /usr/bin/script ${data_dir}/sub-${subID}_moco_logfile_${now}.txt /bin/bash -c "$0 $*"
#     exit 0
# fi

mkdir -p "${data_dir}"


# Check if the input files exist
if [ ! -f "$n_reference" ]; then
    echo "Error: Nulled reference file does not exist: $n_reference"
    exit 1
fi
if [ ! -f "$nn_reference" ]; then
    echo "Error: Notnulled reference file does not exist: $nn_reference"
    exit 1
fi

acquisition=("nulled" "notnulled")

for acq in "${acquisition[@]}"; do

    echo -e "\n === Starting moco for $acq \n"

    # Find all the files in the data_dir that match the pattern
    filenames=($(find ${data_dir} -name "sub*_run-*nordicDenoised_${acq}.nii.gz" ! -name "*desc-moco_*" ! -name "*desc-mocoReference*" ! -name "*desc-noNoiseScans*" | sort -V))

    if [[ $nordic -eq 0 ]]; then

        filenames=($(find ${data_dir} -name "sub*_run-*_${acq}.nii.gz" ! -name "*nordicDenoised*" ! -name "*desc-moco_*" ! -name "*desc-mocoReference*" ! -name "*desc-noNoiseScans*" | sort -V))

    fi

    echo -e "\n Will work on these files: \n"

    for filename in ${filenames[@]}; do 

        echo $filename

    done

    # Remove the last 2 volumes (noise scans) from each file

    for filename in ${filenames[@]}; do 

        # remove noise scans from the end of the time series (it is '-3' due to afni indexing starting from 0) 
        NumVol=`3dinfo -nv $filename`
        echo -e "\n === Removing the 2 noise scans at the end of the time series (there will be $(($NumVol - 2)) volumes) \n"

        # remove the last 2 volumes (noise scans)
        # this is needed to remove the noise scans from the end of the time series (it is '-3' due to afni indexing starting from 0) 

        # Rename file to add _desc-noNoiseScans before _${acq}
        new_filename=$(echo "$filename" | sed "s/_${acq}\.nii\.gz\$/_desc-noNoiseScans_${acq}.nii.gz/" | sed "s/_label-nordicDenoised_${acq}\.nii\.gz\$/_label-nordicDenoised_desc-noNoiseScans_${acq}.nii.gz/")
        echo -e "\n === Renaming file to $new_filename \n"
        3dTcat \
            -prefix $new_filename \
            $filename'[0..'`expr $NumVol - 3`']' \
            -overwrite

    done

    echo -e "\n === Checking that all the runs have the same number of volumes, deleting the extras at the end \n"

    # Find all the files in the data_dir that match the pattern
    filenames=($(find ${data_dir} -name "sub*_run-*nordicDenoised_desc-noNoiseScans_${acq}.nii.gz" | sort -V))

    if [[ $nordic -eq 0 ]]; then

        filenames=($(find ${data_dir} -name "sub*_run-*_desc-noNoiseScans_${acq}.nii.gz" ! -name "*nordicDenoised*" | sort -V))

    fi

    for filename in ${filenames[@]}; do 

        echo $filename

    done

    # Check that all runs have the same number of volumes
    run_volumes=()
    min_volumes=999999

    # Collect number of volumes for each file
    for filename in "${filenames[@]}"; do
        num_volumes=$(3dinfo -nv "$filename")
        run_volumes+=("$num_volumes")
        echo -e "\n Number of volumes in $filename: $num_volumes \n"
        if [ "$num_volumes" -lt "$min_volumes" ]; then
            min_volumes=$num_volumes
        fi
    done

    echo -e "\n Minimum number of volumes: $min_volumes \n"

    # Trim volumes to match the minimum number of volumes
    for i in "${!filenames[@]}"; do
        filename="${filenames[$i]}"
        num_volumes="${run_volumes[$i]}"
        if [ "$num_volumes" -gt "$min_volumes" ]; then
            echo -e "\nTrimming $filename \n  from $num_volumes to $min_volumes volumes \n"
            3dTcat -prefix "${filename%.nii.gz}_trimmed.nii.gz" "$filename[0..$((min_volumes-1))]"
            mv "${filename%.nii.gz}_trimmed.nii.gz" "$filename"
        else
            echo -e "$filename \n has already the minimum number of volumes \n"
        fi
    done

    echo -e "\n === Motion correction \n"

    if [[ $acq == "nulled" ]]; then
        reference=$n_reference
    else
        reference=$nn_reference
    fi

    for filename in  ${filenames[@]}; do
        
        echo -e "\n  === Run moco for:" "${filename} \n"

        # Extract session and run number from the filename
        session_number=$(echo $filename | sed -n 's/.*ses-\([0-9]*\)_task.*/\1/p')
        echo -e "\n  Session number: $session_number"
        run_number=$(echo $filename | sed -n 's/.*run-\([0-9]*\)_.*/\1/p')
        echo -e "  Run number: $run_number"

        # run realignment    
        # remove the -warp line to make it an affine transformation.

        output_name=$(echo "$filename" | sed 's/desc-noNoiseScans/desc-moco/')

        mask_name="${data_dir}/sub-${subID}_ses-${session_number}_task-${taskID}_run-${run_number}_space-epi_desc-brainMask_mask.nii.gz"

        matrix_name="${data_dir}/sub-${subID}_ses-${session_number}_task-${taskID}_run-${run_number}_label-nordicDenoised_acq-${acq}_desc-confoundsMatrix_timeseries.1D"

        param_name="${data_dir}/sub-${subID}_ses-${session_number}_task-${taskID}_run-${run_number}_label-nordicDenoised_acq-${acq}_desc-confounds_timeseries"

        if [[ $nordic -eq 0 ]]; then

            matrix_name="${data_dir}/sub-${subID}_ses-${session_number}_task-${taskID}_run-${run_number}_acq-${acq}_desc-confoundsMatrix_timeseries.1D"

            param_name="${data_dir}/sub-${subID}_ses-${session_number}_task-${taskID}_run-${run_number}_acq-${acq}_desc-confounds_timeseries"

        fi

        # calculate motion alignment, with *solid body (6 DOF)*
        3dAllineate \
            -1Dmatrix_save  $matrix_name \
            -1Dparam_save   $param_name \
            -cost           lpa \
            -prefix         $output_name \
            -base           $reference \
            -source         $filename \
            -weight         ${mask_name} \
            -warp           shift_rotate \
            -final          wsinc5
        
        # copy of the motion paramenters in a easy readable format
        # cp \
        #     ${data_dir}/sub-${subID}_ses-${session_number}_task-${taskID}_run-${run_number}_acq-${acq}_desc-confounds_timeseries.param.1D \
        #     ${data_dir}/sub-${subID}_ses-${session_number}_task-${taskID}_run-${run_number}_acq-${acq}_desc-confounds_timeseries.tsv

        # in case data is an oblique dataset, you might encoure in a motion corrected series which not anymore in the original orientation
        # here we correct for that by copyng back in the header the original orientation info
        if [[ $(3dinfo -is_oblique $reference) == 1 ]]; then

            # copy the full matrix from ref dset to the copy, essentially "putting back" any obliquity
            # info that might have been purged by 3dAllineate

            echo -e "\n === Correcting for possible output misplacement \n"

            3drefit \
                -atrcopy $reference IJK_TO_DICOM_REAL \
                $output_name

        fi 

    done

done