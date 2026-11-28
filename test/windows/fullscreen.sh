#!/bin/sh
app=$1
port=${2:-9224}
dir=$(cd "$(dirname "$0")/.." && pwd -W)
"$app" --url="file:///$dir/fixtures/fullscreen.html" --remote-debugging-port="$port" > /dev/null 2>&1 &
pid=$!
trap 'kill $pid 2> /dev/null; wait $pid 2> /dev/null' EXIT
winpid=$(cat /proc/$pid/winpid)
page_title() {
	curl -fs "http://127.0.0.1:$port/json/list" | python3 -I -c '
import json, sys
print(next((t["title"] for t in json.load(sys.stdin) if t["type"] == "page"), ""))
' 2> /dev/null
}
window_fullscreen() {
	powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$dir/windows/window-fullscreen.ps1" -ProcessId "$winpid" 2> /dev/null | tr -d '\r'
}
wait_for() {
	attempts=40
	while [ $attempts -gt 0 ]; do
		[ "$($1)" = "$2" ] && return 0
		attempts=$((attempts - 1))
		sleep 0.5
	done
	echo "expected $1 $2, found $($1)" >&2
	exit 1
}
press_keys() {
	powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$dir/windows/send-keys.ps1" -ProcessId "$winpid" -Keys "$1" || exit 1
}
wait_for page_title ready
press_keys x
wait_for page_title entered
wait_for window_fullscreen true
press_keys x
wait_for page_title exited
wait_for window_fullscreen false
echo "Fullscreen: window follows the page"
press_keys '{F11}'
wait_for window_fullscreen true
press_keys '{F11}'
wait_for window_fullscreen false
echo "Fullscreen: F11 toggles the window"
