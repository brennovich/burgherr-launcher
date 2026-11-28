#!/bin/sh
app=$1
name=$2
version=$3
info=$(powershell.exe -NoProfile -Command "\$info = (Get-Item '$(cygpath -w "$app")').VersionInfo; \$info.ProductName + ' ' + \$info.ProductVersion" | tr -d '\r')
[ "$info" = "$name $version" ] || { echo "expected product $name $version, found $info"; exit 1; }
echo "Executable resources: $info"
