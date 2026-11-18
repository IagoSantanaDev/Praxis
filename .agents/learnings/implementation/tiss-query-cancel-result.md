# TISS query and cancellation result

When a TISS task consumes the already-open screen, keep post-F8 extraction and
optional cancellation in `tiss_xml/partes.ahk`; leave screen entry/exit to its
orchestrator. Return one per-remessa result map, including a `sem_registros`
state with blank convenio/competencia and the `tiss_sem_registros` fact.

For cancellation, classify only the known MV message modal and one recognized
info/aviso image, then verify the enabled measured button and its expected
label before clicking. The warning follow-up is the explicit Button1 exception:
require a known info/aviso modal and an enabled, labeled Button1, then click it
regardless of which of those two icons is shown.

In AHK probes, `ControlGetFocus` returns the focused control HWND; compare its
ClassNN only after passing that HWND to `ControlGetClassNN`.
