#!/bin/sh

set -eux

# Remove commented-out cdrom media line left over by the Alpine installer
sed -i '/^#.*\/media\//d' /etc/apk/repositories

apk update
apk upgrade --no-cache
cat /etc/alpine-release