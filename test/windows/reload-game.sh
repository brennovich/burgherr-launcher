#!/bin/sh
app=$1
keys=$2
port=${3:-9223}
dir=$(cd "$(dirname "$0")/.." && pwd -W)
"$app" --url="file:///$dir/fixtures/start.html" --remote-debugging-port="$port" > /dev/null 2>&1 &
pid=$!
trap 'kill $pid 2> /dev/null; wait $pid 2> /dev/null' EXIT
page_title() {
	curl -fs "http://127.0.0.1:$port/json/list" | python3 -I -c '
import json, sys
print(next((t["title"] for t in json.load(sys.stdin) if t["type"] == "page"), ""))
' 2> /dev/null
}
wait_for_title() {
	attempts=40
	while [ $attempts -gt 0 ]; do
		[ "$(page_title)" = "$1" ] && return 0
		attempts=$((attempts - 1))
		sleep 0.5
	done
	echo "expected page title $1, found $(page_title)" >&2
	exit 1
}
wait_for_title elsewhere
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$dir/windows/send-keys.ps1" -ProcessId "$(cat /proc/$pid/winpid)" -Keys "$keys" || exit 1
wait_for_title result:start
echo "Reload Game ($keys): start page"
