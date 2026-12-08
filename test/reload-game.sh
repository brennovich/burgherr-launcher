#!/bin/sh
app=$1
menu=$2
menu_item=$3
expected_title=$4
port=${5:-9223}
fixtures_port=$((port + 1000))
python3 -I -m http.server "$fixtures_port" --bind 127.0.0.1 --directory "$(dirname "$0")/fixtures" > /dev/null 2>&1 &
server_pid=$!
until curl -fs "http://127.0.0.1:$fixtures_port/start.html" > /dev/null; do sleep 0.2; done
url="http://127.0.0.1:$fixtures_port/start.html"
"$app" --use-mock-keychain --url="$url" --remote-debugging-port="$port" > /dev/null 2>&1 &
pid=$!
trap 'kill $server_pid $pid 2> /dev/null; wait $pid 2> /dev/null' EXIT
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
wait_for_title "$expected_title"
echo "$menu > $menu_item: $expected_title"
