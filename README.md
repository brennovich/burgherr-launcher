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

## The fix

- Embeds Chromium through [CEF](https://github.com/chromiumembedded/cef), with its own profile in `~/Library/Application Support/Burgherr/CEF`.
- Starts Chromium with `--force_high_performance_gpu` and `--use-webgpu-power-preference=force-high-performance`, so WebGL and WebGPU use the discrete GPU even when the page asks for low power.
- Requests an OpenGL pixel format without offline renderers at launch. This makes macOS switch the display to the discrete GPU. macOS can switch back when the app exits.

## Development

| Command          | Description                                                     |
| ---------------- | --------------------------------------------------------------- |
| `make`           | Build the app into `build/`                                     |
| `make zip`       | Package the app into `build/Burgherr-<version>.zip`             |
| `make install`   | Copy the app to `~/Applications`                                |
| `make uninstall` | Remove the app from `~/Applications`                            |
| `make test`      | Check the GPU, the architectures, the signature and the menu    |
| `make clean`     | Remove `build/`                                                 |

Requires Xcode and CMake 3.21 or later. The first build downloads CEF into `build/cef/`. `make test` needs automatic graphics switching and Burgherr closed, otherwise the display test passes without the app. macOS keeps a `gpuswitch` setting per power source (`pmset -g custom`), so run it on the one set to `2`, often battery power. `make test-reload-game` clicks **View → Reload Game** through System Events, so the terminal needs Accessibility access in **System Settings → Privacy & Security**.

`make` signs the app ad-hoc. To sign with a certificate, pass one of the identities listed by `security find-identity -v -p codesigning`, e.g. `make SIGN_IDENTITY=<SHA-1>`. An ad-hoc signature changes on every build, so the keychain asks again for access to `Chromium Safe Storage` after each one. A certificate keeps the same identity, so **Always Allow** lasts across builds. `make` doesn't re-sign when only `SIGN_IDENTITY` changes, so remove `build/Burgherr.app` first.

The pipeline signs with the certificate in the `MACOS_SIGNING_P12` secret, a base64-encoded `.p12` whose password is in `MACOS_SIGNING_P12_PASSWORD`.
