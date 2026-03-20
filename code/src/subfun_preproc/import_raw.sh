#!/bin/bash

set -e

# get the data

# SCRIPT_PATH="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# cd ${SCRIPT_PATH}

# select subjet and session to convert

subID=$1

sesID=$2

taskID=$3

raw_dir=$4

output_dir=$5

echo -e "\n ≡≡≡ PREPARE RAW DATA \n"


echo -e "\n ≡≡≡ Importing raw data \n"

mkdir -p "${output_dir}"

find "$raw_dir" -name "sub-${subID}_ses-${sesID}_task-${taskID}*" -exec cp -rv -L {} "${output_dir}" \;

gunzip ${output_dir}/*.gz

chmod 777 ${output_dir}/*.nii







