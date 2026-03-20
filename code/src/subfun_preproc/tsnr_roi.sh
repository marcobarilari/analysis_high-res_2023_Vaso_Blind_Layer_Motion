# Get the tsnr for a given ROI
# Usage: tsnr_roi.sh <subID> <sesID> <taskID> <nordic> <roi_image> <tsnr_image> <derivatives_dir>

subID=$1
sesID=$2
taskID=$3
nordic=$4
roi_image=$5
tsnr_image=$6
derivatives_dir=$7

# Create output directory if it doesn't exist
quality_control_dir="${derivatives_dir}/lfmri-qc_task-${taskID}/sub-${subID}/ses-${sesID}"

mkdir -p $quality_control_dir

# Check if the required files exist
if [ ! -f $roi_image ]; then
    echo "Error: ROI image file $roi_image does not exist."
    exit 1
fi  

if [ ! -f $tsnr_image ]; then
    echo "Error: tSNR image file $tsnr_image does not exist."
    exit 1
fi

# if nordic, set label accordingly
label_nordic="label-nordicDenoised_"
if [ $nordic -eq 0 ]; then
    label_nordic=""
fi

# Get the ROI name from the ROI image file
roi_name=$(basename $roi_image | sed 's/\.nii\.gz$//')

# Set the output file name
output_file="${quality_control_dir}/sub-${subID}_ses-${sesID}_task-${taskID}_${label_nordic}desc-tsnrRoi.txt"

# Get the tsnr for the specified ROI using AFNI's 3dTstat
3dTstat -stdev -mask $roi_image $tsnr_image > $output_file