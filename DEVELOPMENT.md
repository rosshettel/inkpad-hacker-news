# Developing HackerNews

Run commands at the repository root. Python 3 and Node.js are sufficient for packaging and logic tests. The reader uses the firmware libraries. No npm install is needed.

## ARM build

Preferred: Docker and the [PocketBook Qt 6 SDK builder](https://github.com/fstanis/pocketbook-sdk-qt6).

```sh
docker run --rm -v "$PWD:/src" -w /src ghcr.io/fstanis/pocketbook-sdk-qt6-builder \
  bash -c 'cmake -B build/sdk && cmake --build build/sdk'
file build/sdk/HackerNews.app
python3 tools/package.py build/sdk/HackerNews.app
unzip -tq build/sdk/HackerNews.zip
```

The archive is written **next to the executable**. Repackage directly after JS or QML edits. The packager checks for little-endian ARM ELF32, embeds `vendor/Readability.js` and `qml/Extract.js` into `Script.js`, and includes both license notices. The `Device.js` used by preview is deliberately excluded.

The initial SDK executable was built in `build/native` with a sparse checkout to avoid downloading the full vendor SDK history. To reproduce from scratch:

```sh
git clone https://github.com/fstanis/pocketbook-sdk-qt6.git build/toolchain
git -C build/toolchain checkout 754e436c7c24b4e2695154e2efffbf7447b4130e
git clone --filter=blob:none --no-checkout --depth=1 https://github.com/pocketbook/SDK_6.3.0.git build/toolchain/sdk
git -C build/toolchain/sdk fetch --depth=1 origin dd8de463733a2bc0d53d1214b64734586fac427e
git -C build/toolchain/sdk checkout FETCH_HEAD -- \
  SDK-B288/usr/arm-obreey-linux-gnueabi/sysroot/usr/local/include \
  SDK-B288/usr/arm-obreey-linux-gnueabi/sysroot/usr/local/lib/libinkview.so \
  SDK-B288/usr/arm-obreey-linux-gnueabi/sysroot/usr/local/lib/libhwconfig.so
docker run --rm -v "$PWD:/src" -w /src ghcr.io/fstanis/pocketbook-sdk-qt6-builder \
  bash -c 'cmake -B build/native -DFETCHCONTENT_SOURCE_DIR_POCKETBOOK-SDK-QT6=/src/build/toolchain && cmake --build build/native'
python3 tools/package.py build/native/HackerNews.app
```

Experimental macOS fallback: `sh tools/offline/build.sh` with Xcode Command Line Tools and Python 3 writes `build/HackerNews.zip`. This inherited minimal ABI layer and linker only cover this launcher. They cannot validate firmware symbols and are not a general SDK replacement.

## Desktop

```sh
node tests/run.js
python3 -m venv build/env
build/env/bin/pip install PySide6==6.8.2.1
build/env/bin/python tests/preview.py
build/env/bin/python tests/preview.py --capture
build/env/bin/python tests/extract.py
```

Preview stages a self-contained copy in `build/preview`. Use `--reset` to clear that preview’s settings. The default uses `tests/Device.js` at 1404 × 1812 with fictional data, no network. Try Jobs for an offline error, the final story on Top page 2 for extraction failure, and the first discussion for deep nesting, a deleted parent and long replies. Arrow and Page keys turn pages; Esc goes back. `--capture` uses a fresh `build/capture` directory for offscreen touch checks and writes PNGs under `screenshots/`. The separate extraction test uses real Qt WebEngine with an offline HTML fixture.

Use `--live` for real HTTP requests in a separate `build/live` profile. `--live --capture` takes timed screenshots of the current feed, first discussion and second article; published content and availability vary. Desktop font substitution can change page breaks.

## Firmware and emulator

The launcher writes `/mnt/ext1/system/inkpad-hn/Device.js` from `ScreenWidth()` and `ScreenHeight() - PanelHeight()`. It redirects stderr to `startup.log`, uses the PocketBook QPA plugin, InkView networking, software rendering, and the firmware QML path. WebEngine's optional initialization symbol must be called before `QGuiApplication`. Only the external reader loads `Session.qml` and creates a WebEngine view.

Verified with [eink-emulator](https://github.com/katadelos/eink-emulator) model `pocketbook-743k3` using a disposable QEMU `-snapshot` of a configured reader. Install the ZIP in `/mnt/ext1`, connect to the open PocketBook-QEMU network and start from Applications. From a guest root console, run `su -s /bin/sh -c /mnt/ext1/applications/HackerNews.app reader`. Chromium stalls if started by a root console; keep its sandbox enabled. The emulator reported 1404 × 1735 usable pixels. The SDK binary fetched a live feed and comments, extracted a GitHub README with a diagram and saved the story. QMP Page Down and Page Up operated the emulated buttons (pages 2 → 3 → 2). The emulator cannot establish actual contrast, waveform behavior or physical button mappings.

On hardware, check launch, touch edges, both page buttons, back, resuming after sleep, reopening Saved without Wi-Fi and handing off **Original**. Record the firmware version and check `startup.log` for QML errors or `Unmapped key` lines. Qt key events may be consumed by firmware.

## Data and layout

- `Network.qml` bounds Firebase work to four active requests, with 16-second deadlines and cancellation on navigation. Eight stories per page, at most three speculative next-page items. `Comments.js` traverses ranked children depth-first, stopping display at an unknown child. A request starts with up to eight candidates and follows at most five additional levels before yielding. No recursive tree download.
- `Paper.js` uses Qt font measurements supplied by `Sheet.qml`. Pages contain measured lines with source offsets; the first article page reserves the measured title block. Indentation caps at four levels. HN markup is tokenized into plain text and style ranges. Only generated emphasis and numeric link references enter Qt StyledText.
- `Reader.qml` downloads HTML with XHR. `Session.qml` runs the generated callback in an off-the-record blank page with a restrictive CSP. Publisher HTML goes into a detached document. No publisher script execution or browser bridge. Only same-origin HTTPS JPEG/PNG/WebP image links are returned for native display. The reader limits accepted HTML to 3 million characters after optional inline image removal, and extracted text to 240,000 characters.
- `library.ini` stores six rankings, 126 recent story records, up to 30 pinned records, 1,500 read IDs and preferences. `positions.ini` stores anchors and folded state. `slot-0.ini` through `slot-41.ini` hold article and comment data, each part limited to 480,000 serialized characters. Least-recently opened unpinned slots are recycled. Cached text is a snapshot; feed refresh does not re-fetch every cached reply. No persistent browser profile is needed.

## Launcher icon

After copying the ZIP contents to a mounted reader, optionally run:

```sh
python3 tools/install_icon.py "/Volumes/YOUR_READER"
```

This installs 104 × 104 grayscale bitmaps and registers `U_HackerNews` in General, replacing a registered InkPadHN entry if present. It saves the original desktop configuration at `system/config/desktop/view.json.before-HackerNews`. Eject and restart. If removing the entry later, preserve other launcher edits made since the backup.
