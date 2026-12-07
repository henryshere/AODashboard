#!/bin/bash
set -euo pipefail

echo "===== UDID ====="
idevice_id -l
echo "===== iOS version ====="
ideviceinfo -k ProductVersion
echo "===== hardware model ====="
ideviceinfo -k ProductType
echo "===== device name ====="
ideviceinfo -k DeviceName
echo "===== syslog (Ctrl-C to stop) ====="
idevicesyslog
