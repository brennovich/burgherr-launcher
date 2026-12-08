#!/bin/sh
app=$1
menu=$2
menu_item=$3
expected_storage=$4
url="file://$(cd "$(dirname "$0")" && pwd)/fixtures/start.html"
port=${5:-9223}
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
osascript -e "tell application \"System Events\" to click menu item \"$menu_item\" of menu \"$menu\" of menu bar 1 of (first process whose unix id is $pid)" > /dev/null || exit 1
wait_for_title "result:start${expected_storage:+ $expected_storage}"
echo "$menu > $menu_item: start page${expected_storage:+, $expected_storage}"
