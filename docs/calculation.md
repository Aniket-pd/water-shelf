# How Water Shelf estimates water use

**Water Shelf estimates water use from your local Codex activity.** It cannot see the electricity consumed by your task, which data center ran it, or how much water that facility used. The ≈ symbol means “approximately.”

For example, **25 prompts at the default rate give 25 × 11 = 275 mL**. That fills 55% of a 500 mL bottle. With token weighting enabled, those same 25 prompts can give a different result.

Two settings control the estimate. Pick a **water source** at the bottom left of the shelf. Choose **Weight estimates by tokens** in the Mac menu bar’s droplet menu to switch between a fixed amount per prompt and an experimental estimate based on workload.

## 1. Choose a water source

Water Shelf uses the means in [Table 1 of OpenAI’s *Inference Water and Energy Use*](https://cdn.openai.com/pdf/inference-energy-and-water-use.pdf#page=11). OpenAI studied a sample of ChatGPT and Codex queries from July 2026. The figures include workloads of very different sizes.

| Shelf view | Reference per prompt | What the water is used for |
| --- | ---: | --- |
| US grid (default) | 11 mL | Generating electricity for US data centers, including attributed evaporation from hydropower reservoirs |
| US grid excl. hydro | 5.7 mL | The same calculation with zero water assigned to hydropower |
| Cooling on site | 0.97 mL | Cooling and operations at the data centers in the study |

**Use one row at a time.** The grid rows are alternative estimates of the same activity. The on-site row covers a different set of facilities. Water Shelf does not add these numbers together or infer the serving grid from your location.

**Why 11 mL when the report also says 0.91 mL?** For US electricity generation, 0.91 mL is the median, the midpoint of the queries. The mean of 11 mL includes the effect of very demanding queries. Water Shelf uses the mean to estimate totals across many prompts. A particular Codex workload can differ substantially from that mix.

## 2. Calculate each prompt

### Fixed mode, the default

Every counted prompt receives the selected reference amount. A one-line question and a long coding task receive the same amount.

```text
Period estimate = number of prompts × reference mL per prompt
```

### Token weighting, optional

Water Shelf compares the prompt with your own recent work. **The active-token definition comes from OpenAI. The local comparison and the 20-prompt threshold are Water Shelf design choices.**

```text
Uncached input = input tokens − cached input tokens
Active tokens  = uncached input + output tokens
Workload ratio = active tokens ÷ your reference active tokens per prompt
Prompt estimate in mL = workload ratio × selected reference mL per prompt
```

For each day, Water Shelf calculates your reference from the **previous 30 local calendar days**, excluding the day being estimated. It divides total active tokens by the number of finished turns with usable token records in that window. Each qualifying turn counts once, regardless of the number of usage updates. At least 20 such turns and a positive total are required.

#### Worked example

Suppose your previous 30 days contain 100 tracked, finished prompts with 400,000 active tokens. Your reference is **4,000 active tokens per prompt**. One new prompt has these example counters.

| Counter | Value | How it enters the calculation |
| --- | ---: | --- |
| Input | 10,000 | Includes context as well as what you typed |
| Cached input | 8,500 | Subtract these reused tokens once |
| Uncached input | 1,500 | 10,000 − 8,500 |
| Output | 500 | Count the full generated output once |
| Reasoning | 200 | Already included in the 500 output tokens |
| Other output | 300 | The remainder of the output |
| **Active tokens** | **2,000** | **1,500 + 500** |

This prompt has half your reference workload. In the US grid view, the estimate is **2,000 ÷ 4,000 × 11 mL = 5.5 mL**. Switching to on-site cooling gives 0.485 mL before display rounding.

Cache writes are shown separately when reported. They receive no extra multiplier. The cache hit rate is cached input divided by total input. Across several prompts the app divides the summed counters, rather than averaging individual hit rates.

#### What if data is missing?

| Situation | Amount assigned |
| --- | --- |
| Valid reference and usage | The token-weighted estimate |
| Valid reference, task still running, no usage yet | Zero while waiting for the first update |
| Finished turn without usable usage | One reference amount |
| Too little history or a zero reference | One reference amount per prompt |
| Only some updates available | The recorded increments only. The estimate may be low. |

The shelf adds the individual amounts **before rounding**. With the example reference above, a 2,000-token prompt, an 8,000-token prompt and one finished prompt missing usage give **5.5 + 22 + 11 = 38.5 mL**. Fixed mode gives **3 × 11 = 33 mL**.

## 3. Check your own numbers

1. Click Pip and pick a date or **Last 24 hours**.
2. With weighting on, open **Token details** at the bottom. The fraction on the button shows how many prompts were weighted out of all counted prompts.
3. Choose **Latest**, then **Older** or **Newer** to inspect a single prompt. Compare its active tokens with the prior 30-day reference. The displayed reference is rounded, so hand calculations can differ slightly.
4. Choose **All** to see the combined token counts, recorded models and the number of weighted, fallback and waiting prompts.

**Today** begins at local midnight. **Last 24 hours** covers the preceding 86,400 seconds. A turn belongs to its start time, or its completion time when the start is missing. A task that crosses midnight stays with the day it started. A rolling total can include prompts with different daily references.

Water Shelf counts distinct top-level Codex turns with a user item. Stopped and failed turns count. Several messages in a single turn can count as one prompt. Linked subagent turns are excluded when the root ID is available. Their work may therefore be absent. Missing or deleted local history can change past estimates and the references used for later days.

## 4. Read the live display

- **Mint number** shows today’s estimate. **Gold number** shows the latest pour, already included in the total. The blue bar shows how full the current container is.
- **Token mode** checks local activity about once a second while visible. Codex can report tokens in batches. Pip animates a new increment over about 1.2 seconds. Token details can briefly show the new amount before the waterline catches up.
- **Fixed mode** animates part of a prompt’s allowance during work and releases the balance when the turn ends. Waiting longer never increases the final allowance. **Reduce motion** skips interpolation.
- **Container fullness** is the volume divided by the current capacity. A 250 mL glass becomes a 500 mL bottle when the estimate exceeds 250 mL. At 251 mL the bottle is about 50% full. The waterline accounts for changing width, so the quarter-volume marks can be unevenly spaced. Preview pours are excluded from history.

## What the estimate can tell you

[OpenAI’s method in section 3.2](https://cdn.openai.com/pdf/inference-energy-and-water-use.pdf#page=7) apportions measured GPU energy using each request’s share of active tokens on a particular engine during a particular hour. The researchers then use facility and power-grid data to estimate water.

Water Shelf has none of those measurements. It uses a personal reference to give heavier tasks more weight. **A workload ratio of two means twice your recent average active tokens. It does not establish that a task consumed twice as much water.** Because the reference is personal, two people can receive different estimates for the same token counts. Avoid using these estimates to compare users, rank models or report an audited footprint.

The model list shows the model names recorded in local turn context. Backend routing may differ. All models use the same reference because the report does not provide model-specific water rates. Prices and time spent in Codex do not enter the formula.

## Data and sources

By default the app reads the local Codex turn index. Token weighting also scans local session files containing conversation text, skips message rows and extracts usage and model metadata. Counters stay in memory on your Mac. See [privacy and compatibility](../README.md#privacy-and-compatibility).

- [OpenAI’s prompt caching guide](https://developers.openai.com/api/docs/guides/prompt-caching/) explains cache reads within input. [The reasoning guide](https://developers.openai.com/api/docs/guides/reasoning/) explains reasoning within output.
- [OpenAI’s token accounting notes](https://github.com/openai/symphony/blob/main/elixir/docs/token_accounting.md) distinguish a new usage increment from a cumulative thread total. Water Shelf sums valid increments and skips repeated cumulative snapshots. Increments can arrive several times per prompt.
- For the exact implementation, see [rate and turn selection](../Sources/History.swift), [usage parsing](../Sources/Usage.swift), [the daily reference and fallback rules](../Sources/Workload.swift), [pour timing and geometry](../Sources/Pour.swift) and [calculation tests](../Tests/main.swift).
