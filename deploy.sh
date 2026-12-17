#!/usr/bin/env bash
set -e

if [[ "${#}" -lt 2 ]]; then
  echo "Minimum 2 parameters are required."
  echo "Usage:"
  echo "  ./deploy.sh <os-name> <os-version>"
  echo "Supported OS: alpine[3.25.1]"
  exit 1
fi

cd "${1}" || {
  echo "Directory '${1}' not found.";
  exit 1
}
dir="${1}"
shift 1

########################
# Initialization
printf "${LC}⏳ [${dir}] %s" "Initializing packer..."
if packer init .; then
  printf "${LC}✅ [${dir}] %s\n" "Initialization completed"
else
  printf "${LC}❌ [${dir}] %s\n" "Initialization Failed"
  exit 1
fi
########################

bash deploy.sh "${@}"
