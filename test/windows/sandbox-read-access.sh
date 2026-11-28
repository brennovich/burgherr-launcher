#!/bin/sh
app=$1
dir=$(mktemp -d "$HOME/burgherr-sandbox.XXXXXX")
trap 'rm -rf "$dir"' EXIT
cp -r "$(dirname "$app")/." "$dir"
"$(dirname "$0")/../page-title.sh" "$dir/$(basename "$app")" 'data:text/html,<title>result:ok</title>' > /dev/null || { echo "expected the page to load from $dir"; exit 1; }
acl=$(MSYS2_ARG_CONV_EXCL='*' icacls "$(cygpath -w "$dir")" | tr -d '\r')
case "$acl" in
	*"ALL RESTRICTED APPLICATION PACKAGES:(OI)(CI)(RX)"*) ;;
	*) echo "$acl"; echo "expected ALL RESTRICTED APPLICATION PACKAGES:(OI)(CI)(RX) on $dir, the sandboxed processes need it"; exit 1;;
esac
echo "Sandbox read access: granted on a fresh folder"
