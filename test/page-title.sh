#!/bin/sh
app=$1
url=$2
port=${3:-9222}
"$app" --use-mock-keychain --url="$url" --remote-debugging-port="$port" > /dev/null 2>&1 &
pid=$!
trap 'kill $pid 2> /dev/null; wait $pid 2> /dev/null' EXIT
attempts=40
while [ $attempts -gt 0 ]; do
	title=$(curl -fs "http://127.0.0.1:$port/json/list" | python3 -I -c '
import json, sys
print(next((t["title"] for t in json.load(sys.stdin) if t["type"] == "page"), ""))
' 2> /dev/null)
	case "$title" in result:*) echo "${title#result:}"; exit 0;; esac
	attempts=$((attempts - 1))
	sleep 0.5
done
echo "no result title from $url" >&2
exit 1
