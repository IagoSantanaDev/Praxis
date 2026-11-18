# AHK Switch Multiple Values

In AutoHotkey v2, group alternatives in one `case` using comma-separated values instead of consecutive empty `case` labels.

## What Happened

While converting both FFCV result-fact types through the same branch, consecutive empty `case` labels did not group the values; the skip result was silently omitted from the UI. The probe exposed the missing item, and the comma-separated case fixed it in `Praxis` during `Cancelar & Abrir Remessa`.

## Takeaway

Use `case "result_a", "result_b":` when multiple values share one switch body, then run a focused probe that exercises each alternative.

## History

- 2026-11-18 (`Praxis/Cancelar & Abrir Remessa`): initial
