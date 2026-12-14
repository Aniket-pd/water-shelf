# Changelog

## 1.3.1 — 2026-12-14

- Open the [calculation guide](docs/calculation.md) from the README or the app’s help dialog.
- See a worked example for the selected water source and calculation mode.
- Check the published examples in the automated tests. The calculation itself is unchanged.

## 1.3.0 — 2026-12-14

- Opt into token weighting from the droplet menu. Pip responds to new local usage records when enough history is available.
- Inspect input, caching, output, reasoning and active tokens by prompt, day and reported model.
- See the reference workload and fallback counts. The relative estimate is experimental, and the original per-prompt mode remains available.

## 1.2.0 — 2026-12-14

- Give the water estimate its own click-through pixel panel above Pip, with room for the total, capacity and current pour.
- Keep digits and units at stable positions as the numbers update. The blue bar always shows container fullness.
- Place the display below or beside Pip when there isn’t enough room above.

## 1.1.0 — 2026-12-14

- Follow each prompt’s estimated water as it pours, with a live counter and a separate gold gauge for the incoming amount.
- See a 15 mL measuring tube, quarter-volume marks and waterlines calibrated to each container’s shape.
- Keep the shelf and companion in sync during short and concurrent tasks. The animation does not change the final estimate.

## 1.0.0 — 2026-12-14

- Meet Pip, a floating pixel-art otter who follows Codex on macOS.
- Browse dated water containers, compare everyday volumes and view the last 24 hours.
- Choose one of three report-based water estimates.
- Install and update from source with one script. All tracking runs locally.
