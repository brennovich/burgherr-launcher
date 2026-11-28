#!/bin/sh
app=$1
url="file://$(cd "$(dirname "$0")" && pwd)/fixtures/start.html"
port=${2:-9223}
"$app" --use-mock-keychain --url="$url" --remote-debugging-port="$port" > /dev/null 2>&1 &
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
osascript -e "tell application \"System Events\" to click menu item \"Reload Game\" of menu \"View\" of menu bar 1 of (first process whose unix id is $pid)" > /dev/null || exit 1
wait_for_title result:start
echo "Reload Game: start page"
