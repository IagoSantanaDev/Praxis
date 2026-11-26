# AHK GDI+ Shutdown Crash

Calling `GdiplusShutdown` from AutoHotkey v2 on this station crashes the whole process with `0xC0000005`, so any script that prints via GDI+ dies right after finishing the print job.

## What Happened

`Protocolo.ahk` printed the replica through GDI+ (`GdiplusStartup` / `GdiplusShutdown`) and closed by itself at the end of the macro. The log stopped before `CONCLUÍDO`, which looked like a flow bug. A minimal probe reproducing only `GdiplusStartup` followed by `GdiplusShutdown` also crashed with `0xC0000005`, proving the failure was in the shutdown call, not in the report flow.

_AutoHotkey v2.0.30, Windows Server, `GdiplusShutdown` called with both `"UPtr"` and `"Ptr"` token types._

## Takeaway

Initialize GDI+ once per session and never call `GdiplusShutdown` in this environment. Dispose the images and streams created for each print (`GdipDisposeImage` + `ObjRelease`), but keep the startup token alive until the process exits. The per-session leak is bounded, and the process no longer dies after printing.

Validate with an external probe that starts GDI+, draws one page to a memory DC, frees the image, and exits without calling `GdiplusShutdown`.

## History

- 2026-11-26 (`Praxis/Protocolo`): initial finding while fixing the macro closing at the end.
