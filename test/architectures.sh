#!/bin/sh
app=$1
archs=$2
thin=$(find "$app" -type f -exec sh -c 'archs=$1; shift; for file; do lipo -info "$file" > /dev/null 2>&1 && ! lipo "$file" -verify_arch $archs && echo "$file: $(lipo -archs "$file")"; done; true' _ "$archs" {} +)
[ -z "$thin" ] || { echo "$thin"; echo "expected $archs"; exit 1; }
echo "Mach-O architectures: $archs"
