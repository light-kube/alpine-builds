#!/usr/bin/env bash

dir="${PWD##*/}"

########################
# Locating variable file
printf "${LC}⏳ [${dir}] %s\n" "Checking for variable files..."
: "${1:?"2nd parameter 'Version' is missing"}"
version="${1}"; shift 1
[[ -d "${version}" ]] && ls -lrth "${version}" || {
  printf "${LC}❌ [${dir}] %s\n" "Version not found"
  exit 1
}
eval "export ${dir^^}_ISO_VERSION=\"${version}\""
variable_file="${version}/variable.pkrvars.hcl"
variable_param="-var-file=${variable_file}"
printf "${LC}✅ [${dir}] %s\n" "Variable Argument: ${variable_param}"
########################

########################
# Validate
validation_command="packer validate ${variable_param} ."
printf "${LC}⏳ [${dir}] Running Validate command: %s\n" "packer validate ${variable_param} ."
if eval "${validation_command}"; then
  printf "${LC}✅ [${dir}] %s\n" "Validation completed"
else
  printf "${LC}❌ [${dir}] %s\n" "Validation failed"
  exit 1
fi
########################

########################
# Build
printf "${LC}⏳ [${dir}] %s\n" "Starting Build..."
export PACKER_LOG=true
[[ -d "${PWD}/log" ]] || mkdir -p "${PWD}/log"
export PACKER_LOG_PATH="${PWD}/log/build-$(date +"%s").log"
parallel_builds="$(grep -c 'source "virtualbox-iso"' sources.pkr.hcl)"
#build_command="packer build -force -parallel-builds=${parallel_builds} ${variable_param} ${*} ."
build_command=""
if eval "${build_command}"; then
  printf "${LC}✅ [${dir}] %s\n" "Build completed"
  for file in $(ls -R */*/*.ova); do
    file_name="${file##*/}"
    printf "${LC}⏳ [${dir}] %s" "Generating SHA256 hash for ${file_name}..."
#    echo "sha256:$(shasum -a 256 "${file}" | cut -d' ' -f1)  ${file_name}" > "${file}.sha256"
    echo -n "sha256:$(shasum -a 256 "${file}" | cut -d' ' -f1)" > "${file}.sha256"
    printf "${LC}✅ [${dir}] %s\n" "Generated SHA256 hash for ${file_name}"
  done
else
  printf "${LC}❌ [${dir}] %s\n" "Build failed"
  exit 1
fi
unset PACKER_LOG PACKER_LOG_PATH
########################
