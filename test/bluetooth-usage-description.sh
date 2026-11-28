#!/bin/sh
app=$1
description=$(plutil -extract NSBluetoothAlwaysUsageDescription raw "$app/Contents/Info.plist") || { echo "expected NSBluetoothAlwaysUsageDescription, macOS kills the app when Chromium reads Bluetooth devices"; exit 1; }
echo "Bluetooth usage description: $description"
