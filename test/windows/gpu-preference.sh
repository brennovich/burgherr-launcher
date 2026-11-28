#!/bin/sh
app=$1
key='HKCU\Software\Microsoft\DirectX\UserGpuPreferences'
path=$(cygpath -w "$(cd "$(dirname "$app")" && pwd)/$(basename "$app")")
MSYS2_ARG_CONV_EXCL='*' reg delete "$key" /v "$path" /f > /dev/null 2>&1
"$(dirname "$0")/../page-title.sh" "$app" 'data:text/html,<title>result:ok</title>' > /dev/null || { echo "expected the page to load"; exit 1; }
preference=$(MSYS2_ARG_CONV_EXCL='*' reg query "$key" /v "$path" 2> /dev/null | tr -d '\r' | sed -n 's/.*REG_SZ *//p')
[ "$preference" = "GpuPreference=2;" ] || { echo "expected GpuPreference=2; for $path, found ${preference:-nothing}"; exit 1; }
echo "GPU preference: $preference"
