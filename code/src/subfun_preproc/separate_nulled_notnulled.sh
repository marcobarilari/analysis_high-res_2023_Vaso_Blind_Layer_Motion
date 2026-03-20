# !bin/bash

set -e


subID=$1
sesID=$2
taskID=$3
nb_dummies=$4
output_dir=$5

## Split the nulled and not nulled volumes

echo -e "\n ≡≡≡ Split the nulled and not nulled volumes \n"

# read the files to work with
input_files=$(find "${output_dir}" -name "*_boldcbv.nii")

echo "${input_files}"

cnt=1

for filename in ${output_dir}/*_boldcbv.nii ; do

    echo ""
    echo "processing:" "${filename}"
    echo ""

    # remove x nb of dummies cause we are not in steady state just yet
    3dTcat \
        -prefix "${filename}" \
        "${filename}"'['$nb_dummies'..$]' \
        -overwrite

    filename_nulled=$(echo ${filename} | sed "s/_boldcbv.nii/_nulled.nii/g")

    3dcalc -a "${filename}"'[0..$(2)]' -expr 'a' -datum short -prefix $filename_nulled -overwrite
    
    filename_notnulled=$(echo ${filename} | sed "s/_boldcbv.nii/_notnulled.nii/g")

    3dcalc -a "${filename}"'[1..$(2)]' -expr 'a' -datum short -prefix $filename_notnulled -overwrite

    cnt=$(($cnt+1))

done
