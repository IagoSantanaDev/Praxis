"""Runner unico dos probes AutoHotkey do Praxis.

Roda cada `tests/probes/*.ahk` (exceto helpers) com o binario real do
AutoHotkey, watchdog por prazo e leitura do marcador que o probe grava em
`%TEMP%\\Praxis\\<probe>-<A_ScriptHwnd>.txt`. O marcador e a unica prova
de sucesso: exit code do AHK nao distingue probe que passou de probe que
travou, e o shim do Chocolatey devolve sucesso mesmo com falha.

Uso: python tests/checks/rodar_probes.py [--timeout SEGUNDOS] [--probe NOME]
Sai com 0 se todos passarem, 1 se algum falhar ou travar, 2 se nao houver
binario do AutoHotkey. Probes que exigem MV (suffixo _mv) contam como falha
quando a pre-condicao nao for cumprida; isso e esperado fora do MV.
"""

import pathlib
import subprocess
import sys
import time

RAIZ = pathlib.Path(__file__).resolve().parents[2]
PROBES = RAIZ / "tests" / "probes"
# %TEMP% do Windows, onde os probes gravam o marcador. Usa o diretorio
# temporario do sistema em vez de caminho pessoal hardcoded.
import os
import tempfile
TEMP_PRAXIS = pathlib.Path(os.environ.get("TEMP") or os.environ.get("TMP") or tempfile.gettempdir()) / "Praxis"

AHK_CANDIDATOS = [
    str(RAIZ / "vendor" / "AutoHotkey64.exe"),
    r"C:\ProgramData\chocolatey\lib\autohotkey.portable\tools\AutoHotkey64.exe",
    r"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe",
]

AJUDANTES = {"ajudantes.ahk"}


def achar_ahk() -> str | None:
    for caminho in AHK_CANDIDATOS:
        if pathlib.Path(caminho).exists():
            return caminho
    return None


def rodar_probe(ahk: str, probe: pathlib.Path, prazo: int) -> tuple[str, str]:
    """Devolve (status, detalhe). status in {OK, FAIL, TIMEOUT, SEM_MARCADOR}."""
    marcadores_antes = set(TEMP_PRAXIS.glob(f"{probe.stem}-*.txt"))
    proc = subprocess.Popen(
        [ahk, "/ErrorStdOut=utf-8", str(probe), "--quiet"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    inicio = time.monotonic()
    while proc.poll() is None and (time.monotonic() - inicio) < prazo:
        time.sleep(0.25)
    if proc.poll() is None:
        proc.kill()
        proc.wait()
        return "TIMEOUT", f"nao terminou em {prazo}s"
    # Marcador novo: arquivo que nao existia antes desta execucao. Sem
    # marcador novo, o probe nao gravou resultado (ou travou) - nao cair em
    # marcador antigo, que falsificaria o resultado.
    candidatos = [p for p in TEMP_PRAXIS.glob(f"{probe.stem}-*.txt") if p not in marcadores_antes]
    if not candidatos:
        return "SEM_MARCADOR", "probe nao gravou marcador novo (travou ou stderr/dialogo de #Warn?)"
    marcador = max(candidatos, key=lambda p: p.stat().st_mtime)
    texto = marcador.read_text(encoding="utf-8-sig", errors="replace").strip()
    primeira = texto.splitlines()[0] if texto else ""
    if primeira.startswith("OK:"):
        return "OK", primeira
    if primeira.startswith("FAIL:"):
        return "FAIL", texto
    if primeira.startswith("SKIP:"):
        return "SKIP", texto
    return "SEM_MARCADOR", texto or "(marcador vazio)"


def main() -> int:
    ahk = achar_ahk()
    if ahk is None:
        print("ERRO: binario AutoHotkey64.exe nao encontrado.")
        return 2

    prazo = 120
    filtro = None
    args = sys.argv[1:]
    i = 0
    while i < len(args):
        if args[i] == "--timeout" and i + 1 < len(args):
            prazo = int(args[i + 1])
            i += 2
            continue
        if args[i] == "--probe" and i + 1 < len(args):
            filtro = args[i + 1]
            i += 2
            continue
        i += 1

    probes = sorted(p for p in PROBES.glob("*.ahk") if p.name not in AJUDANTES)
    if filtro:
        probes = [p for p in probes if p.stem == filtro or filtro in p.stem]
    if not probes:
        print("ERRO: nenhum probe encontrado.")
        return 1

    resultados = []
    for probe in probes:
        status, detalhe = rodar_probe(ahk, probe, prazo)
        resultados.append((probe.name, status, detalhe))
        print(f"{status}: {probe.name}")
        if status != "OK":
            for linha in detalhe.splitlines()[1:]:
                print(f"      {linha}")

    ok = sum(1 for _, s, _ in resultados if s == "OK")
    falhas = [n for n, s, _ in resultados if s != "OK"]
    print(f"\n{ok}/{len(resultados)} probes OK.")
    if falhas:
        print("FALHARAM: " + ", ".join(falhas))
        return 1
    print("OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
