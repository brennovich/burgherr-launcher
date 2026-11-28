#!/bin/sh
app=$1
url="file://$(cd "$(dirname "$0")" && pwd)/fixtures/fullscreen.html"
port=${2:-9224}
"$app" --use-mock-keychain --url="$url" --remote-debugging-port="$port" > /dev/null 2>&1 &
pid=$!
trap 'kill $pid 2> /dev/null; wait $pid 2> /dev/null' EXIT
process="first process whose unix id is $pid"
page_title() {
	curl -fs "http://127.0.0.1:$port/json/list" | python3 -I -c '
import json, sys
print(next((t["title"] for t in json.load(sys.stdin) if t["type"] == "page"), ""))
' 2> /dev/null
}
window_fullscreen() {
	osascript -e "tell application \"System Events\" to get value of attribute \"AXFullScreen\" of window 1 of ($process)" 2> /dev/null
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
press_key() {
	osascript -e "tell application \"System Events\" to tell ($process) to set frontmost to true" -e "tell application \"System Events\" to keystroke \"x\"" > /dev/null || exit 1
}
wait_for page_title ready
press_key
wait_for page_title entered
wait_for window_fullscreen true
press_key
wait_for page_title exited
wait_for window_fullscreen false
echo "Fullscreen: window follows the page"
