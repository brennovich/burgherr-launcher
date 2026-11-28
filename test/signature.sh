#!/bin/sh
app=$1
identity=$2
codesign --verify --deep --strict "$app" || exit 1
echo "Signature: valid"
authority=$(codesign -dvv "$app" 2>&1 | sed -n 's/^Authority=//p' | head -1)
[ "$identity" = - ] || [ -n "$authority" ] || { echo "expected signature by $identity, found ad-hoc"; exit 1; }
echo "Signature authority: ${authority:-ad-hoc}"
