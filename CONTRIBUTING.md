# Maintaining Water Shelf

Use macOS 14+ with Apple Command Line Tools or Xcode. The app uses AppKit and Apple's SQLite library. No package manager or service account is needed.

## Local checks

```sh
./test.sh
./build.sh
open ".build/Water Shelf.app"
```

Quit the installed copy before running a development build. To test an update, run `./install.sh` twice. Verify only one droplet appears and any saved position survives. Check that switching applications hides Pip. Check the shelf, arrow keys, last 24 hours, all three water views, reduced motion and Esc. Confirm that previewing does not change counts.

## Code map

| File | Responsibility |
| --- | --- |
| Sources/main.swift | Window placement, activity polling, menu and app lifecycle |
| Sources/History.swift | Turn index reader, date windows, water assumptions and units |
| Sources/Usage.swift | Incremental read-only session scanner and token counter validation |
| Sources/Workload.swift | Daily baselines, weighting, fallback coverage and period totals |
| Sources/TokenDetails.swift | Token and model breakdown for a period or individual prompt |
| Sources/Pour.swift | Per-turn interpolation and calibrated vessel geometry |
| Sources/Readout.swift | Live readings, non-interactive display layout and sample preview |
| Sources/Companion.swift | Floating panel, dragging, pump and water animation |
| Sources/Shelf.swift | Shelf interactions, dates and summaries |
| Sources/Room.swift and Pixel.swift | Original pixel art and rendering helpers |
| Tests/main.swift | Temporary database fixtures for the history reader |
| build.sh and install.sh | Local build, ad-hoc signing, safe upgrade and launch |

If Codex changes the schema, start with a small synthetic fixture that reproduces the change. Check both existing and new formats. Use read-only metadata and avoid selecting message text. When adding a container, update the capacities and the visible profile together. The tests integrate every cross-section back to volume. Keep estimates separate from measured usage. Cite a primary source for changes to water rates.

Use `xcrun swift-format format -i -r Sources Tests` with Xcode 26 to format Swift. Preview artwork can be regenerated with `./scripts/preview.sh` on a Mac with a graphical session and ffmpeg installed. It uses synthetic activity. Keep real usage, personal paths, databases, generated builds and private screenshots out of commits and issues.

## Publishing a release

1. Update both version fields in Info.plist and add notes to CHANGELOG.md. Increment the integer build number.
2. Run the local checks and check GitHub Actions on the commit being released. Test a clean install and an upgrade.
3. Tag the tested commit with a version like `v1.0.1`. Publish a stable GitHub release with those notes. Keep the installer at the repository root so the README prompt continues to work.
4. Download the public release source archive, extract to a fresh folder and run `./install.sh`. Verify that the menu and panel appear and the installed version is correct. GitHub automatically supplies the source archive.

To roll back, download an earlier release and run its installer. Local preferences survive an app replacement.
