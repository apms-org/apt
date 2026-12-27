#!/bin/bash
# Installs the packages with apt in a clean Debian or Ubuntu container.
# Usage: test.sh <repository URL> <key file or URL> [package...]
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

URL="$1"
KEY="$2"
shift 2

install -d /etc/apt/keyrings
if [ -f "$KEY" ]; then
    install -m 644 "$KEY" /etc/apt/keyrings/apm.asc
else
    apt-get update -qq
    apt-get install -y -qq --no-install-recommends curl ca-certificates > /dev/null
    curl -fsSL "$KEY" -o /etc/apt/keyrings/apm.asc
fi
echo "deb [signed-by=/etc/apt/keyrings/apm.asc] $URL ./" > /etc/apt/sources.list.d/apm.list

apt-get update
apt-get install -y --no-install-recommends "$@"

for package in "$@"; do
    dpkg -s "$package" | grep -E '^(Package|Status|Version|Architecture):'
    dpkg --verify "$package"
    case "$package" in
        pm) pm --version ;;
        apm-desktop) /opt/APM/resources/bin/pm --version ;;
    esac
done
