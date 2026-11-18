# Probe Log Initialization

Probes that inspect `CaminhoLogAtual()` must explicitly initialize the execution log before reading it.

## What Happened

A focused TISS probe called `FileRead(CaminhoLogAtual())` after `IniciarExecucao`, but the path was still empty because execution startup does not open a log. Calling `IniciarRegistroNaPasta(A_Temp "\\Praxis\\logs")` before the tested flow initialized the file; the probe then verified the logged no-records event successfully.

_Discovered in `Praxis` during task `Tarefa 1`._

## Takeaway

When a probe asserts log contents, start the logger with `IniciarRegistro()` or `IniciarRegistroNaPasta()` after `IniciarExecucao()`; the latter is appropriate for isolated test output.

## History

- 2026-11-18 (`Praxis/Tarefa 1`): initial
