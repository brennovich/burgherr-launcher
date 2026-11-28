#!/bin/sh
app=$1
port=${2:-9225}
dir=$(cd "$(dirname "$0")/.." && pwd -W)
expected="$(cd "$dir/.." && pwd -W)/assets/icon.png"
"$app" --url='data:text/html,<title>result:ok</title>' --remote-debugging-port="$port" > /dev/null 2>&1 &
pid=$!
trap 'kill $pid 2> /dev/null; wait $pid 2> /dev/null' EXIT
attempts=40
until curl -fs "http://127.0.0.1:$port/json/list" | grep -q 'result:ok'; do
	attempts=$((attempts - 1))
	[ $attempts -gt 0 ] || { echo "expected the page to load" >&2; exit 1; }
	sleep 0.5
done
winpid=$(cat /proc/$pid/winpid)
if [ -n "$ICON_OUTPUT" ]; then
	mkdir -p "$(cygpath -u "$ICON_OUTPUT")"
	output=$(cygpath -w "$ICON_OUTPUT")
fi
for kind in 0:title-bar 1:taskbar; do
	difference=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$dir/windows/window-icon.ps1" -ProcessId "$winpid" -Kind "${kind%%:*}" -Expected "$expected" ${output:+-Save "$output\\${kind#*:}"} | tr -d '\r')
	case "$difference" in
		none|'') echo "expected a ${kind#*:} icon, found none"; exit 1;;
	esac
	[ "$difference" -le 16 ] || { echo "expected the ${kind#*:} icon to match assets/icon.png, mean difference $difference of 255"; exit 1; }
	echo "Window icon (${kind#*:}): matches assets/icon.png, mean difference $difference of 255"
done
