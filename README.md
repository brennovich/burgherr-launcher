<div align="center">
  <h3>
    <img src="assets/icon.png" alt="Burgherr icon" width="128" height="128"><br>
    Burgherr: A.D. 1157
  </h3>
  <p>
    March of Brandenburg
  </p>
  <p>
    <i>A macOS and Windows launcher that opens <a href="https://burgherrgame.com/">Burgherr</a> on your fastest GPU.</i>
  </p>
</div>

<hr>

## Why

On laptops with two GPUs, browsers render WebGL and WebGPU on the integrated one and keep the display on it too. The game ends up on the slower GPU.

## Install

Download the latest zip for your system from [Releases](https://github.com/brennovich/burgherr-launcher/releases/latest).

### macOS

The app is signed but not notarized, so macOS blocks the first launch:

1. Unzip it and move `Burgherr.app` to `/Applications` or `~/Applications`.
2. Open it and close the warning.
3. In **System Settings → Privacy & Security**, click **Open Anyway** next to the Burgherr message and confirm with your password.

Or remove the quarantine attribute from the terminal:

```sh
xattr -dr com.apple.quarantine /Applications/Burgherr.app
```

### Windows

1. Unzip `Burgherr-<version>-windows-x64.zip` and move the `Burgherr` folder where you want to keep it.
2. Open `Burgherr.exe`. The app is not signed, so Windows shows **Windows protected your PC**. Click **More info**, then **Run anyway**.

## How it works

- Embeds Chromium through [CEF](https://github.com/chromiumembedded/cef) with its own profile, in `~/Library/Application Support/Burgherr/CEF` on macOS and `%LOCALAPPDATA%\Burgherr\CEF` on Windows.
- Starts Chromium with `--force_high_performance_gpu` and `--use-webgpu-power-preference=force-high-performance`, so WebGL and WebGPU use the discrete GPU even when the page asks for low power.
- Starts Chromium with `--gpu-disk-cache-size-kb=262144`, which raises the limit of each GPU shader cache in the profile from 6 MiB to 256 MiB.
- On macOS, leaves the display on the integrated GPU, which shows the frames the discrete GPU renders. Switching the display to the discrete GPU makes window moves stutter after the app quits, until the next restart.
- On Windows, sets the app to **High performance** in `HKCU\Software\Microsoft\DirectX\UserGpuPreferences`, the same value **Settings → Display → Graphics** writes.
- On Windows, keeps the Chromium sandbox on and grants `ALL RESTRICTED APPLICATION PACKAGES` read access to the app folder, which the sandboxed processes need.

## Development

| Command          | Description                                                            |
| ---------------- | ---------------------------------------------------------------------- |
| `make`           | Build the app into `build/`                                            |
| `make zip`       | Package it into `build/Burgherr-<version>-macos-universal.zip`         |
| `make install`   | Copy it to `~/Applications`                                            |
| `make uninstall` | Remove it from `~/Applications`                                        |
| `make bump`      | Bump the patch version in `Info.plist`, or `PART=minor` / `PART=major` |
| `make test`      | Check the GPU, architectures, signature, menu, fullscreen and bump     |
| `make clean`     | Remove `build/`                                                        |
