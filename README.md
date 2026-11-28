<div align="center">
  <h3>
    <img src="assets/icon.png" alt="Burgherr icon" width="128" height="128"><br>
    Burgherr
  </h3>
  <p>
    A macOS wrapper app that opens <a href="https://burgherrgame.com/">Burgherr</a> ensuring the best possible GPU setting.
  </p>
</div>

<hr>

## The issue

On a Mac with both an integrated and a discrete GPU, Chrome renders WebGL and WebGPU on the integrated GPU by default, and the display stays on the integrated GPU too. The game runs on the slower GPU.

## Usage

Requires [Google Chrome](https://www.google.com/chrome/) installed in `/Applications`. Download the latest version of the launcher from the [Releases](https://github.com/brennovich/burgherr-launcher/releases/latest) page.

The app is not signed, so macOS blocks it the first time you open it. To allow it:

1. Unzip it and move `Burgherr.app` to `/Applications` or `~/Applications`.
2. Open it. macOS shows a warning that it can't verify the app; close the warning.
3. Go to **System Settings → Privacy & Security**, scroll to **Security** and click **Open Anyway** next to the message about Burgherr.
4. Confirm with **Open Anyway** and your password.

Alternatively, remove the quarantine attribute from the terminal:

```sh
xattr -dr com.apple.quarantine /Applications/Burgherr.app
```

## The fix

- Starts Chrome in app mode with its own profile and the flags `--force_high_performance_gpu` and `--use-webgpu-power-preference=force-high-performance`, so WebGL and WebGPU use the discrete GPU even when the page asks for low power.
- Runs `hold-discrete-gpu`, a small helper that requests an OpenGL pixel format without offline renderers. This makes macOS switch the display to the discrete GPU. The helper exits when Chrome exits, and macOS can switch back.

## Development

| Command          | Description                                                     |
| ---------------- | --------------------------------------------------------------- |
| `make`           | Build the app into `build/`                                     |
| `make zip`       | Package the app into `build/Burgherr-<version>.zip`             |
| `make install`   | Copy the app to `~/Applications`                                |
| `make uninstall` | Remove the app from `~/Applications`                            |
| `make test`      | Check that WebGL, WebGPU and the display use the AMD GPU        |
| `make clean`     | Remove `build/`                                                 |

Requires Google Chrome in `/Applications` and the Xcode command line tools.
