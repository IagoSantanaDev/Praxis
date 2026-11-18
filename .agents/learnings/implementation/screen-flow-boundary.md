# Screen Flow Boundary

The `estrutura_telas.py` gate requires every function in a screen's `fluxo.ahk` to have a caller outside that screen module.

## What Happened

While adding nonfatal handling for a recognized TISS no-records result, a private helper in `tiss_xml/fluxo.ahk` failed the boundary gate because only `GerarXmlTiss` is a public entry point. Moving the helper to `tiss_xml/partes.ahk` preserved the public flow boundary; the gate and focused probe then passed.

_Discovered in `Praxis` during task `Tarefa 1`._

## Takeaway

Keep public screen entry points in `fluxo.ahk`; put internal screen actions and result handling in `partes.ahk` or `auxiliares.ahk` so the boundary gate can distinguish public flows from private steps.

## History

- 2026-11-18 (`Praxis/Tarefa 1`): initial
