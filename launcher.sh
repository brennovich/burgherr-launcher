#!/bin/sh
"$(dirname "$0")/hold-discrete-gpu" $$ < /dev/null > /dev/null 2>&1 &
[ $# -eq 0 ] && set -- --app="@URL@"
profile="${BURGHERR_PROFILE:-$HOME/Library/Application Support/@APP_NAME@}"
local_state="$profile/Local State"
if [ -f "$local_state" ]; then
	plutil -insert browser -dictionary "$local_state" > /dev/null 2>&1
	plutil -replace browser.confirm_to_quit -bool NO "$local_state"
else
	mkdir -p "$profile" && echo '{"browser":{"confirm_to_quit":false}}' > "$local_state"
fi
exec "@CHROME@" \
	--user-data-dir="$profile" \
	--force_high_performance_gpu \
	--use-webgpu-power-preference=force-high-performance \
	--no-first-run \
	--no-default-browser-check \
	--disable-sync \
	--disable-background-networking \
	--disable-component-update \
	--disable-default-apps \
	--disable-domain-reliability \
	--disable-breakpad \
	"$@"
