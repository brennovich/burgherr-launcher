#!/bin/sh
app=$1
expected_gpu=$2
dir=$(cd "$(dirname "$0")" && { pwd -W 2> /dev/null || pwd; })
adapter=$("$dir/page-title.sh" "$app" "file:///${dir#/}/fixtures/webgpu-adapter.html")
echo "WebGPU adapter: $adapter"
case "$adapter" in *"$expected_gpu"*) ;; *) echo "expected $expected_gpu GPU"; exit 1;; esac
