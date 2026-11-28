#!/bin/sh
app=$1
expected_gpu=$2
"$app" --use-mock-keychain --url=about:blank > /dev/null 2>&1 &
pid=$!
sleep 5
display=$(system_profiler SPDisplaysDataType | awk '/Chipset Model/ {gpu = $0} /Main Display/ {print gpu; exit}')
kill $pid
wait $pid
echo "Display GPU:${display#*:}"
case "$display" in *"$expected_gpu"*) ;; *) echo "expected display on $expected_gpu GPU"; exit 1;; esac
