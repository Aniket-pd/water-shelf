<p align="center"><img src="docs/pip.gif" width="196" alt="Pip the otter pumping water into a glass"></p>

# Water Shelf

Pip is a tiny pixel-art river otter who works alongside you in Codex for Mac. When you send a prompt, Pip pumps water into a container. Click Pip to see a shelf of dated cups, bottles and pitchers, each filled according to that day's estimated water use.

## Copy this into Codex

```text
Install or update Water Shelf on this Mac from https://github.com/Aniket-pd/water-shelf. Download the latest stable GitHub release source into a temporary folder, review and run ./install.sh without sudo, and verify the app is running.
```

Use the same prompt for updates. Water Shelf builds locally on macOS 14 or later with Apple Command Line Tools or Xcode. If the tools are missing, run `xcode-select --install`, complete Apple's installation dialog and paste the prompt again. No API key, Homebrew or administrator access is required by Water Shelf.

Prefer Terminal? Download the **Source code (zip)** from the [latest release](https://github.com/Aniket-pd/water-shelf/releases/latest), extract it, open that folder in Terminal and run `./install.sh`. The installer builds, locally signs, verifies and opens `~/Applications/Water Shelf.app`. It replaces only a previous Water Shelf install at that path.

![A wooden shelf showing twelve days of sample activity](docs/shelf.png)

*Illustration with sample data.*

## Meet Pip

- **Drag** Pip to an unobtrusive spot. The position follows your Codex window.
- **Hover** to see today's estimate. **Click** to open the shelf.
- **Select a date** to see its everyday equivalent. Use the arrow keys to browse and Esc to close.
- **Last 24 hours** shows a rolling total. Each shelf label represents a local calendar day.
- **Right-click Pip** or open the menu bar droplet to preview the animation, hide Pip, reset the position, reduce motion or quit.

Pip appears when Codex is in front. Water Shelf runs separately from Codex and leaves its companion settings alone. Open Water Shelf from your Applications folder after a restart. To uninstall, quit from the droplet menu and move the app to the Trash.

## Reading the live pour

Pip starts pouring when a local Codex turn appears. The large mint number is today’s estimate. The gold number tracks the latest prompt. The blue bar and percentage always show how full the container is. The panel uses fixed digit positions and updates up to four times a second. Clicks pass through the panel to Codex. Hover between prompts to check the total. Try **Preview animation** from the droplet menu to watch a single sample without changing your history.

One prompt at the default rate fills **11 mL of a 15 mL measuring tube**, about 73%. As your day progresses, Pip moves the water to larger vessels. Each white graduation marks another quarter of the container’s capacity. The marks can be closer together in wider sections. A jump to a larger container can lower the waterline even as total millilitres increase.

Codex provides start and finish events. The animation eases the estimate in while a prompt runs and pours the remainder at completion. Its pace is illustrative. It cannot measure water flow or predict the amount of work remaining. Reduce Motion shows the full estimate immediately.

## What the water means

The estimate is the number of local user turns multiplied by one of the means from [OpenAI's report, Table 1](https://cdn.openai.com/pdf/inference-energy-and-water-use.pdf#page=11). Pick a view at the bottom left of the shelf.

| View | Water per prompt | What it represents |
| --- | ---: | --- |
| US grid, default | 11 mL | Water consumed generating electricity at US sites |
| US grid excluding hydro | 5.7 mL | The same estimate without reservoir evaporation |
| Cooling on site | 0.97 mL | Water consumed at the data center |

These are separate scenarios based on July 2026 ChatGPT and Codex traffic. The US grid estimate may be a poor match for your region. Hardware, task complexity and cooling systems vary. **Water Shelf cannot measure the actual water used by a specific prompt.** Longer animations never add extra water.

## Privacy and compatibility

Water Shelf opens `~/.codex/thread_history_1.sqlite` read-only. It queries turn IDs, dates and status, and checks for a user item. It never selects prompt or response text. It uses window bounds to position the overlay and saves preferences on your Mac. No screenshots, telemetry, remote services or separate activity log are involved in tracking. Opening the linked report uses your browser.

A prompt here means one distinct top-level turn with a user item. Stopped and failed turns count. Subagent calls are excluded when the root ID is available. Multiple messages in one turn may count once. Days with missing records can look empty. Codex's local schema is internal and can change. If tracking stops, [report an issue](https://github.com/Aniket-pd/water-shelf/issues) with your macOS and Codex versions. Please keep your database, logs and prompts private.

## Development

Run `./test.sh` for synthetic SQLite tests and `./build.sh` to build without installing. See [Contributing](CONTRIBUTING.md) for the code map, checks and release process.

Independent community project. Released under the [MIT license](LICENSE).
