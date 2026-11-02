"""Runner unico dos probes AutoHotkey do Praxis.

Roda cada `tests/probes/*.ahk` (exceto helpers) com o binario real do
AutoHotkey, watchdog por prazo e leitura do marcador que o probe grava em
`%TEMP%\\Praxis\\<probe>-<A_ScriptHwnd>.txt`. O marcador e a unica prova
de sucesso: exit code do AHK nao distingue probe que passou de probe que
travou, e o shim do Chocolatey devolve sucesso mesmo com falha.

Uso: python tests/checks/rodar_probes.py [--timeout SEGUNDOS] [--probe NOME]
Sai com 0 se todos passarem ou forem pulados, 1 se algum falhar ou travar,
2 se nao houver binario do AutoHotkey. Probes que exigem MV ou desktop
declarado (PULADO) nao derrubam o codigo de saida.
"""

import pathlib
import subprocess
import sys
import time

RAIZ = pathlib.Path(__file__).resolve().parents[2]
PROBES = RAIZ / "tests" / "probes"
import os
import tempfile
TEMP_PRAXIS = pathlib.Path(os.environ.get("TEMP") or os.environ.get("TMP") or tempfile.gettempdir()) / "Praxis"

AHK_CANDIDATOS = [
    str(RAIZ / "vendor" / "AutoHotkey64.exe"),
    r"C:\ProgramData\chocolatey\lib\autohotkey.portable\tools\AutoHotkey64.exe",
    r"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe",
]

AJUDANTES = {"ajudantes.ahk"}

# Probes que exigem MV aberto ou desktop interativo: fora do MV sao PULADO,
# nao FALHA. Declaracao explicita; manter esta lista curta.
REQUER_MV_OU_DESKTOP = {
    "captura",
    "ocr",
    "ocr_degradacao",
    "envio_ocr_parser",
    "envio_popup_ocr",
    "impressao_mv",
    "impressao_envio_mv",
    "relatorio_mv",
    "relatorio_ler_edit1",
}

ARTEFATOS_BUILD = [
    "Praxis_Version.ahk",
    "Praxis_IntegrityManifest.ahk",
    "Praxis_RuntimeImages.ahk",
]


def achar_ahk() -> str | None:
    for caminho in AHK_CANDIDATOS:
        if pathlib.Path(caminho).exists():
            return caminho
    return None


def artefatos_build_presentes() -> bool:
    pasta = RAIZ / "build" / "generated"
    return all((pasta / nome).exists() for nome in ARTEFATOS_BUILD)


def rodar_probe(ahk: str, probe: pathlib.Path, prazo: int) -> tuple[str, str]:
    """Devolve (status, detalhe). status in {OK, FAIL, TIMEOUT, SEM_MARCADOR, PULADO}."""
    if probe.stem in REQUER_MV_OU_DESKTOP:
        return "PULADO", "probe exige MV aberto ou desktop interativo"
    if probe.stem in {"ponte_ui", "registro", "integridade_pacote"} and not artefatos_build_presentes():
        return "PULADO", r"artefatos de build\generated ausentes (rode tools/build-praxis.ps1)"

    marcadores_antes = set(TEMP_PRAXIS.glob(f"{probe.stem}-*.txt"))
    stderr_path = TEMP_PRAXIS / f"{probe.stem}-stderr.txt"
    TEMP_PRAXIS.mkdir(parents=True, exist_ok=True)
    try:
        stderr_path.unlink(missing_ok=True)
    except OSError:
        pass
    proc = subprocess.Popen(
        [ahk, "/ErrorStdOut=utf-8", str(probe), "--quiet"],
        stdout=subprocess.DEVNULL,
        stderr=stderr_path.open("w", encoding="utf-8", errors="replace"),
    )
    inicio = time.monotonic()
    while proc.poll() is None and (time.monotonic() - inicio) < prazo:
        time.sleep(0.25)
    if proc.poll() is None:
        proc.kill()
        proc.wait()
        detalhe = f"nao terminou em {prazo}s"
        try:
            err = stderr_path.read_text(encoding="utf-8", errors="replace").strip()
            if err:
                detalhe += "\n" + err
        except OSError:
            pass
        return "TIMEOUT", detalhe
    candidatos = [p for p in TEMP_PRAXIS.glob(f"{probe.stem}-*.txt") if p not in marcadores_antes]
    if not candidatos:
        detalhe = "probe nao gravou marcador novo (travou ou stderr/dialogo de #Warn?)"
        try:
            err = stderr_path.read_text(encoding="utf-8", errors="replace").strip()
            if err:
                detalhe += "\nstderr:\n" + err
        except OSError:
            pass
        return "SEM_MARCADOR", detalhe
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
    # Probes que esperam prazo longo por desenho (varredura de imagem em janela
    # sintetica). O runner nao pode mascarar TIMEOUT deles com o prazo global.
    prazos_por_probe = {"controles": 300, "envio_partes": 300, "fechamento_partes": 300}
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
        prazo_probe = prazos_por_probe.get(probe.stem, prazo)
        status, detalhe = rodar_probe(ahk, probe, prazo_probe)
        resultados.append((probe.name, status, detalhe))
        print(f"{status}: {probe.name}")
        if status not in ("OK", "PULADO", "SKIP"):
            for linha in detalhe.splitlines()[1:]:
                print(f"      {linha}")

    ok = sum(1 for _, s, _ in resultados if s in ("OK", "PULADO", "SKIP"))
    falhas = [n for n, s, _ in resultados if s not in ("OK", "PULADO", "SKIP")]
    pulados = [n for n, s, _ in resultados if s in ("PULADO", "SKIP")]
    print(f"\n{ok}/{len(resultados)} probes OK ou PULADO.")
    if pulados:
        print("PULADOS: " + ", ".join(pulados))
    if falhas:
        print("FALHARAM: " + ", ".join(falhas))
        return 1
    print("OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
