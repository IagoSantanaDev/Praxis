# AHK Undefined Helpers Block Script Loading

AutoHotkey v2 can show a modal load-time warning when code calls an undefined function. The script may produce no stderr or probe marker because execution never reaches the probe body.

## What Happened

`ModalMvDesconhecido` called `HasVal`, which did not exist in the project. The probe appeared to hang with no marker. Replacing the call with a local array scan removed the warning and the focused probe ran.

## Takeaway

Before using a helper, search for its definition or verify it is a documented built-in. When an AHK probe has no marker and empty stderr, inspect the live process for a modal load-time warning instead of assuming the tested flow is waiting.

## History

- 2026-11-19: found while validating FFCV modal enumeration.