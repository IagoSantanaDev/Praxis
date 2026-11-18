# AHK Configuracao Static Properties

`Configuracao` is a class of generated static properties, not a mutable `Map`.

## What Happened

A probe tried to shorten a timeout with `Configuracao.TimeoutTelaMs := 500` and failed with `Property is read-only`. `lib/base/configuracao.ahk` declares the timeout as a static class property.

## Takeaway

Do not mutate generated `Configuracao` properties in probes. If a timeout must be shortened, pass it through an existing function parameter; otherwise keep the configured value and account for its wait in the probe budget.

## History

- 2026-11-18: discovered while validating the popup refactor.
