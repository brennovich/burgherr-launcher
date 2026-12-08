#!/bin/sh
app=$1
app_name=$2
url="file://$(cd "$(dirname "$0")" && pwd)/fixtures/start.html"
local_state="$BURGHERR_PROFILE/Local State"
pid=
trap 'kill $pid 2> /dev/null; wait $pid 2> /dev/null' EXIT
window() {
	osascript -e "tell application \"System Events\" to get $1 of window 1 of (first process whose unix id is $pid)" 2> /dev/null
}
set_window() {
	osascript -e "tell application \"System Events\" to set $1 of window 1 of (first process whose unix id is $pid) to $2" > /dev/null || exit 1
}
wait_for() {
	attempts=40
	while [ $attempts -gt 0 ]; do
		[ "$(window "$1")" = "$2" ] && return 0
		attempts=$((attempts - 1))
		sleep 0.5
	done
	echo "expected window $1 $2, found $(window "$1")" >&2
	exit 1
}
launch() {
	"$app" --use-mock-keychain --url="$url" > /dev/null 2>&1 &
	pid=$!
	wait_for "value of attribute \"AXMain\"" true
}
quit() {
	osascript -e "tell application \"System Events\" to click menu item \"Quit $app_name\" of menu \"$app_name\" of menu bar 1 of (first process whose unix id is $pid)" > /dev/null || exit 1
	wait $pid
}
centered() {
	osascript -l JavaScript -e '
ObjC.import("AppKit")
function centered(width, height) {
	const screen = $.NSScreen.screens.objectAtIndex(0)
	const area = screen.visibleFrame
	const x = area.origin.x + Math.floor((area.size.width - width) / 2)
	const y = screen.frame.size.height - area.origin.y - area.size.height + Math.floor((area.size.height - height) / 2)
	return `${x}, ${y}`
}
centered('"$(window size)"')
'
}
expect_centered() {
	wait_for position "$(centered)"
}

rm -rf "$BURGHERR_PROFILE"
launch
expect_centered
set_window position "{200, 150}"
set_window size "{900, 600}"
quit
launch
wait_for position "200, 150"
wait_for size "900, 600"
echo "Window state: reopens with the last bounds"

set_window "value of attribute \"AXFullScreen\"" true
wait_for "value of attribute \"AXFullScreen\"" true
quit
launch
wait_for "value of attribute \"AXFullScreen\"" true
set_window "value of attribute \"AXFullScreen\"" false
wait_for "value of attribute \"AXFullScreen\"" false
wait_for position "200, 150"
wait_for size "900, 600"
echo "Window state: reopens fullscreen with the last bounds behind it"

quit
python3 -I -c '
import json, sys
path = sys.argv[1]
with open(path) as file:
    state = json.load(file)
state["burgherr"]["window"].update(x=100000, y=100000)
with open(path, "w") as file:
    json.dump(state, file)
' "$local_state" || exit 1
launch
expect_centered
echo "Window state: opens centered when no display shows the last bounds"
