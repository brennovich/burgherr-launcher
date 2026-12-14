#!/bin/sh
app=$1
gpus=$(system_profiler SPDisplaysDataType | grep -c 'Chipset Model')
if [ "$gpus" -gt 1 ]; then expectation=present; else expectation=absent; fi
echo "GPUs: $gpus"
"$(dirname "$0")/browser-switch.sh" "$app" force_high_performance_gpu "$expectation"
