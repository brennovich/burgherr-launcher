#!/bin/sh
set -eu

ditto "$1" "$3"
universal_app=$(cd "$3" && pwd)
cd "$2"

find . -type f -not -path '*/_CodeSignature/*' | while IFS= read -r file; do
	target="$universal_app/$file"
	if [ ! -e "$target" ]; then
		ditto "$file" "$target"
	elif lipo -info "$file" > /dev/null 2>&1; then
		lipo -create "$target" "$file" -output "$target"
	elif ! cmp -s "$file" "$target"; then
		echo "$file differs between architectures" >&2
		exit 1
	fi
done
