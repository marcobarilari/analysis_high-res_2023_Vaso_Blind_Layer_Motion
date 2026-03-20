# SCRIPT TO WARP THE RIM012 MASKS AND ROIS TO EPI SPACE FOR THE VASO MOTION PROJECT
#
# It works with bids-like RIM012 segmentations from layer-MAP pipeline* and the outputs of localizer analyses
#
# How to run from within the code/src directory:
# bash run_warp_masksAndLayersToEPI.sh <subID> <taskID>
#
# It gets as input:
# - subject ID
# - task ID (bimodalMotionVis / bimodalMotionAud) 

#* Barilari, M., Koiso, K., Taylor, P., Gulban, O. F., Glen, D., Bandettini, P., Collignon, Olivier, & Huber, L. (2026). 
# layer-MAP (Modular Analysis Pipeline) (0.2.0). Zenodo. https://doi.org/10.5281/zenodo.18937199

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

# === cofigure code
# linux
# matlabpath=/usr/local/MATLAB/R2018a/bin/matlab
# mac
matlabpath=/Applications/MATLAB_R2024a.app/bin/matlab

# Configure the layer-MAP pipeline (open this script to input your paths and preferences)
export layer-MAP_dir=${code_dir}/lib/layer-MAP
export layer-MAP_logfiles_dir=$derivatives_dir/layer-MAP-logfiles/sub-${subID}
source ${code_dir}/lib/layer-MAP/config_layer-MAP_pipeline.sh

# === Select what to run
GET_RAW_ROIS=0
ORIENT_LOC_ROIS_TO_MAIN_TASK_SESSION=0
WARP_UNIT1_TO_EP1=0
UPSAMPLE_VASO_T1W=0
WARP_RIM_TO_EPI=0
WARP_ROIS_TO_EPI=0
# ! VISUAL INSPECTION AND MANUAL EDITING IF NECESSARY
MAKE_RIM123=0
# ! VISUAL INSPECTION AND MANUAL EDITING IF NECESSARY
MAKE_LAYERS=1
# === 



mkdir -p $derivatives_dir/lfmri-roi/sub-${subID}/roi

# Get the rois form the inputs folder and copy them to the derivatives folder for the current subject

if [ $GET_RAW_ROIS -eq 1 ]; then

    cp $raw_roi_dir/sub-${subID}/roi/*mask.nii $derivatives_dir/lfmri-roi/sub-${subID}/roi

fi

# Move the ROIs from the localizers (ses-01) to the VASO motion task (ses-02) orientation

if [ $ORIENT_LOC_ROIS_TO_MAIN_TASK_SESSION -eq 1 ]; then

    echo -e "\n ≡≡≡ Orient ROIs from localizers and RIM012 to ses-02 \n"

    $matlabpath -nodisplay -nosplash -nodesktop \
        -r "subID='$subID'; \
        root_dir='$root_dir'; \
        addpath(fullfile('$code_dir', 'src', 'lfmri-stats-layers', '6_rois')); \
        reorient_mask_to_session_space(subID, root_dir); \
        exit"

fi

# Warp the UNIT1 of ses-2 to epi space, this will be used as reference for the other masks and rois

if [ $WARP_UNIT1_TO_EP1 -eq 1 ]; then

    echo -e "\n ≡≡≡ Warp UNIT1 to ses-02 \n"

    destination_file=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_ses-02_acq-r0p75_space-individual_desc-skullstripped_UNIT1.nii

    if [ ! -f "$destination_file" ]; then
        cp $raw_anat_dir/sub-${subID}/ses-02/anat/sub-${subID}_ses-02_acq-r0p75_space-individual_desc-skullstripped_UNIT1.nii \
           $destination_file

        gzip $destination_file
    else
        echo "File $destination_file already exists. Skipping copy."
    fi
    
    # Create a spherical mask to use as weight mask for the registration, this hekps ANTs to focus on the region of interest and improve the registration quality

    mask_weight_image=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_space-individualSes02_desc-sphere${radius}mmMTp_mask.nii.gz

    # Check if mask_weight_image exists
    if [ ! -f "$mask_weight_image" ]; then
        echo -e "The weight mask image does not exist, I will created based on the provided coordinates  \n"
        
        radius=20  # Radius in millimeters

        # Define the voxel coordinates and radius
        # Which values to consider? Eg in FSLeyes, these coordinates are thos from the "Voxel location" in the 3dcalc -a $reference_image 
        # which in this case is the UNIT1 of session 2

        # Function to set coordinates based on subID
        set_coordinates() {
            case $1 in
                EB01) x=144; y=64; z=177 ;;
                EB02) x=146; y=69; z=191 ;;
                EB03) x=145; y=86; z=197 ;;
                EB05) x=134; y=73; z=193 ;;
                EB06) x=152; y=69; z=187 ;;
                EB07) x=149; y=71; z=192 ;;
                EB08) x=147; y=72; z=196 ;;
                EB09) x=145; y=65; z=201 ;;
                EB10) x=149; y=69; z=204 ;;
                EB11) x=152; y=57; z=175 ;;
                SC03) x=139; y=66; z=204 ;;
                SC04) x=156; y=69; z=198 ;;
                SC07) x=149; y=67; z=196 ;;
                SC08) x=151; y=80; z=203 ;;
                SC09) x=143; y=69; z=196 ;;
                SC10) x=146; y=72; z=200 ;;
                SC11) x=146; y=70; z=201 ;;
                SC12) x=152; y=80; z=173 ;;
                SC13) x=140; y=53; z=172 ;;
                SC14) x=152; y=69; z=182 ;;
                *) echo "Unknown subID: $1"; exit 1 ;;
            esac
        }
        
        # Set the coordinates based on the subID
        set_coordinates $subID
        
        # Define the output filename
        output_mask="sub-${subID}_space-individualSes02_desc-sphere${radius}mmMTp_mask.nii.gz"
        reference_image=${root_dir}/inputs/blam_anat_bidspm-preproc/sub-${subID}/ses-02/anat/sub-${subID}_ses-02_acq-r0p75_space-individual_desc-skullstripped_UNIT1.nii

        echo -e "\nCoordinates are: $x $y $z\n"
        # Create the sphere mask using 3dcalc
        3dcalc \
            -a $reference_image \
            -expr "step($radius - sqrt((i-$x)^2 + (j-$y)^2 + (k-$z)^2))" \
            -prefix $derivatives_dir/lfmri-roi/sub-${subID}/roi/$output_mask \
            -overwrite

    fi


    # Warp the UNIT1 to epi space using ANTs, this will be used as reference for the other masks and rois

    export ITK_GLOBAL_DEFAULT_NUMBER_OF_THREADS=2

    image_to_warp=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_ses-02_acq-r0p75_space-individual_desc-skullstripped_UNIT1.nii.gz
    epi_image=$derivatives_dir/lfmri-preproc_task-$taskID/sub-${subID}/anat/sub-${subID}_ses-02_task-${taskID}_run-average_space-epi_acq-vaso_label-nordicDenoised_T1w.nii.gz
    output_dir=$derivatives_dir/lfmri-roi/sub-${subID}/roi
    output_prefix=sub-${subID}_space-EPISes02rightMT_ANTs

    coreg_ants_anat_to_epi.sh \
        $image_to_warp \
        $epi_image \
        $mask_weight_image \
        $output_dir \
        $output_prefix

fi

# Upsample the T1w image extracted from vaso

if [ $UPSAMPLE_VASO_T1W -eq 1 ]; then


    echo -e "\n ≡≡≡ Upsample vaso T1w \n"

    image_to_resample=$derivatives_dir/lfmri-preproc_task-$taskID/sub-${subID}/anat/sub-${subID}_ses-02_task-${taskID}_run-average_space-epi_acq-vaso_label-nordicDenoised_T1w.nii.gz
    output_dir=$derivatives_dir/lfmri-preproc_task-$taskID/sub-${subID}/anat/
    output_filename=sub-${subID}_ses-02_task-${taskID}_run-average_space-epi_res-0p25_acq-vaso_label-nordicDenoised_T1w.nii.gz
    resample_iso_factor=3

    resample_ants_image_iso_factor.sh \
        $image_to_resample \
        $output_dir \
        $output_filename \
        $resample_iso_factor

fi

# Move rim012 to epi space for manual editing (if necessary) and then reacting final rim and layers

if [ $WARP_RIM_TO_EPI -eq 1 ]; then

    echo -e "\n ≡≡≡ Warp RIM012 to EPI ses-02 \n"

    mask_to_warp=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_space-individualSes02_desc-rim012_dseg.nii.gz
    epi_image_upsampled=$derivatives_dir/lfmri-preproc_task-$taskID/sub-${subID}/anat/sub-${subID}_ses-02_task-${taskID}_run-average_space-epi_res-0p25_acq-vaso_label-nordicDenoised_T1w.nii.gz
    MTxfm=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_space-EPISes02rightMT_ANTs_1Warp.nii.gz
    MTgenericAffine=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_space-EPISes02rightMT_ANTs_0GenericAffine.mat
    output_dir=$derivatives_dir/lfmri-roi/sub-${subID}/roi
    output_filename=sub-${subID}_space-EPISes02rightMT_desc-rim012_dseg.nii.gz

    coreg_ants_mask_to_epi.sh \
        $mask_to_warp \
        $epi_image_upsampled \
        $MTxfm \
        $MTgenericAffine \
        $output_dir \
        $output_filename

fi

#!!!! THE NAME OF THE MASK CHANGES DEPENDING ON THE GROUP AND TYPE OF LOCALIZER

if [ $WARP_ROIS_TO_EPI -eq 1 ]; then

    echo -e "\n ≡≡≡ Warp ROIs to EPI ses-02 \n"

    # Assign the find result to a variable
    rois_to_warp=$(find "$derivatives_dir/lfmri-roi/sub-${subID}/roi" -type f -name '*individualSes02*mask.nii.gz')

    # Loop through the rois_to_warp
    echo "$rois_to_warp" | while read -r roi; do
        
        echo "Warping this ROI: $roi"

        mask_to_warp=$roi

        # Change individualSes02 to EPISes02 in the filename and save to output_filename
        output_filename=$(basename "$(echo "$roi" | sed 's/individualSes02/EPISes02rightMT/')")
        
        MTxfm=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_space-EPISes02rightMT_ANTs_1Warp.nii.gz
        MTgenericAffine=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_space-EPISes02rightMT_ANTs_0GenericAffine.mat
        output_dir=$derivatives_dir/lfmri-roi/sub-${subID}/roi
        epi_image_upsampled=$derivatives_dir/lfmri-preproc_task-$taskID/sub-${subID}/anat/sub-${subID}_ses-02_task-${taskID}_run-average_space-epi_res-0p25_acq-vaso_label-nordicDenoised_T1w.nii.gz

        echo "Output file: $output_dir/$output_filename"

        coreg_ants_mask_to_epi.sh \
            $mask_to_warp \
            $epi_image_upsampled \
            $MTxfm \
            $MTgenericAffine \
            $output_dir \
            $output_filename

    done

fi 

################################################################
#      VISUAL INSPECTION AND MANUAL EDITING IF NECESSARY       #
################################################################=

# Make final RIM with 1 2 3 labels 

if [ $MAKE_RIM123 -eq 1 ]; then

    echo -e "\n ≡≡≡ MAKE warped RIM123 \n"

    input_rim=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_space-EPISes02rightMT_desc-rim012_dseg.nii.gz
    output_dir=$derivatives_dir/lfmri-roi/sub-${subID}/roi
    output_filename=sub-${subID}_space-EPISes02rightMT_desc-rim123_dseg.nii.gz

    make_afni_laynii_rim123.sh \
        $input_rim \
        $output_dir \
        $output_filename

fi

################################################################
#      VISUAL INSPECTION AND MANUAL EDITING IF NECESSARY       #
################################################################

if [ $MAKE_LAYERS -eq 1 ]; then

    ## Make layers

    mask_roi="Ses02rightMT"
    desc="7layers"

    echo -e "\n ≡≡≡ MAKE warped $desc  \n"

    input_rim123=$derivatives_dir/lfmri-roi/sub-${subID}/roi/sub-${subID}_space-EPISes02rightMT_desc-rim123_dseg.nii
    nb_layers=7
    output_dir=$derivatives_dir/lfmri-roi/sub-${subID}/roi
    output_filename=sub-${subID}_space-EPI"${mask_roi}"_desc-"${desc}".nii.gz

    make_laynii_layers.sh \
        $input_rim123 \
        $nb_layers \
        $output_dir \
        $output_filename

    mask_roi="Ses02rightMT"
    desc="3layers"

    echo -e "\n ≡≡≡ MAKE warped $desc  \n"

    input_rim123=$derivatives_dir/lfmri-roi/sub-${subID}/sub-${subID}_space-EPISes02rightMT_desc-rim123_dseg.nii
    nb_layers=3
    output_dir=$derivatives_dir/lfmri-roi/sub-${subID}
    output_filename=sub-${subID}_space-EPI"${mask_roi}"_desc-"${desc}".nii.gz

    make_laynii_layers.sh \
        $input_rim123 \
        $nb_layers \
        $output_dir \
        $output_filename

fi