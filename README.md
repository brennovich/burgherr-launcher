<div align="center">
  <h3>
    <img src="assets/icon.png" alt="Burgherr icon" width="128" height="128"><br>
    Burgherr: A.D. 1157
  </h3>
  <p>
    March of Brandenburg
  </p>
  <p>
    <i>A macOS and Windows wrapper app that opens <a href="https://burgherrgame.com/">Burgherr</a> ensuring the best possible GPU setting.</i>
  </p>
</div>

<hr>

## The issue

On a Mac with both an integrated and a discrete GPU, Chrome renders WebGL and WebGPU on the integrated GPU by default, and the display stays on the integrated GPU too. The game runs on the slower GPU. Windows laptops with two GPUs also give browsers the integrated GPU by default.

## Usage

Download the latest version of the launcher from the [Releases](https://github.com/brennovich/burgherr-launcher/releases/latest) page.

The app is signed but not notarized, so macOS blocks it the first time you open it. To allow it:

1. Unzip it and move `Burgherr.app` to `/Applications` or `~/Applications`.
2. Open it. macOS shows a warning that it can't verify the app; close the warning.
3. Go to **System Settings → Privacy & Security**, scroll to **Security** and click **Open Anyway** next to the message about Burgherr.
4. Confirm with **Open Anyway** and your password.

Alternatively, remove the quarantine attribute from the terminal:

```sh
xattr -dr com.apple.quarantine /Applications/Burgherr.app
```

### Windows

1. Download `Burgherr-<version>-windows-x64.zip`, unzip it and move the `Burgherr` folder where you want to keep it.
2. Open `Burgherr.exe`. The app is not signed, so Windows shows **Windows protected your PC**. Click **More info**, then **Run anyway**.

## The fix

- Embeds Chromium through [CEF](https://github.com/chromiumembedded/cef), with its own profile in `~/Library/Application Support/Burgherr/CEF`.
- Starts Chromium with `--force_high_performance_gpu` and `--use-webgpu-power-preference=force-high-performance`, so WebGL and WebGPU use the discrete GPU even when the page asks for low power.
- Requests an OpenGL pixel format without offline renderers at launch. This makes macOS switch the display to the discrete GPU. macOS can switch back when the app exits.
- On Windows, sets the app to **High performance** in `HKCU\Software\Microsoft\DirectX\UserGpuPreferences`, the value that **Settings → Display → Graphics** writes. The profile is in `%LOCALAPPDATA%\Burgherr\CEF`.
- On Windows, runs with the Chromium sandbox and grants `ALL RESTRICTED APPLICATION PACKAGES` read access to the app folder at launch, which the sandboxed processes need.

## Development

| Command          | Description                                                                         |
| ---------------- | ----------------------------------------------------------------------------------- |
| `make`           | Build the app into `build/`                                                         |
| `make zip`       | Package the app into `build/Burgherr-<version>.zip`                                 |
| `make install`   | Copy the app to `~/Applications`                                                    |
| `make uninstall` | Remove the app from `~/Applications`                                                |
| `make bump`      | Bump the patch version in `Info.plist`, `PART=minor` or `PART=major` for the others |
| `make test`      | Check the GPU, the architectures, the signature, the menu, fullscreen and the bump  |
| `make clean`     | Remove `build/`                                                                     |

On Windows, `make` builds `build/windows64/Release/Burgherr.exe` and `make zip` packages `build/Burgherr-<version>-windows-x64.zip`. It needs Visual Studio 2022 with the C++ workload, CMake, Git Bash, GNU make and `python3` on the `PATH`. `make test` checks the launch, the sandbox folder access, the GPU preference, the executable resources, the GPU, Reload Game and fullscreen.
