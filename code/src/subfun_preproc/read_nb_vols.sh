

subID=EB05

taskID=bimodalMotionAud

data_dir=/mnt/HD_jupiter/marcobarilari/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox/outputs/derivatives/lfmri-preproc_task-${taskID}/sub-${subID}/func

filenames=($(find ${data_dir} -name "sub*_run-*nordicDenoised_nulled.nii.gz" | sort -V))

echo -e "\n Will work on these files: \n"


for filename in ${filenames[@]}; do 

    echo $filename

done

for filename in "${filenames[@]}"; do
    num_volumes=$(3dinfo -nv "$filename")
    echo $num_volumes 
done