#!/bin/sh
makefile=$1
plist=$2
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
expect_bump() {
	part=$1
	expected=$2
	cp "$plist" "$dir/Info.plist"
	plutil -replace CFBundleShortVersionString -string 1.2.3 "$dir/Info.plist"
	make -s -C "$dir" -f "$makefile" bump ${part:+PART=$part} > /dev/null 2>&1
	version=$(plutil -extract CFBundleShortVersionString raw "$dir/Info.plist")
	[ "$version" = "$expected" ] || { echo "expected bump ${part:-default} of 1.2.3 to give $expected, found $version" >&2; exit 1; }
}
expect_bump "" 1.2.4
expect_bump minor 1.3.0
expect_bump major 2.0.0
expect_bump build 1.2.3
echo "Bump: 1.2.3 -> 1.2.4, 1.3.0, 2.0.0"
