#!/bin/sh
app=$1
expected_gpu=$2
dir=$(cd "$(dirname "$0")" && { pwd -W 2> /dev/null || pwd; })
renderer=$("$dir/page-title.sh" "$app" "file:///${dir#/}/fixtures/renderer.html")
echo "WebGL renderer: $renderer"
case "$renderer" in *"$expected_gpu"*) ;; *) echo "expected $expected_gpu GPU"; exit 1;; esac
