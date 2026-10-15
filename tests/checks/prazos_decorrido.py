"""Guard de prazo por decorrido.

`A_TickCount` no AutoHotkey é int32 e zera depois de ~49,7 dias de máquina
ligada. Um prazo escrito como `A_TickCount + timeout` vira, depois da virada,
um prazo negativo — ou seja, espera de zero, sem erro visível. A armadilha está
registrada no `AGENTS.md` da V2 e a decisão 1.34 já a corrigiu em
`lib/telas/tiss_xml/partes.ahk`, que mede por decorrido.

Este guard reprova quando acha `A_TickCount +` em código de `lib/`, fora de
comentário. A forma certa é `A_TickCount - inicio >= timeout`, com `inicio`
lido uma única vez antes do laço.

Ele confere **nome, não comportamento**: a soma e o decorrido são equivalentes
enquanto o contador não vira, e só a rodada longa distingue os dois. Quem
prova a espera em si são os probes de `esperas`, `imagens` e `janelas`.

Uso: python tests/checks/prazos_decorrido.py
"""

import pathlib
import re
import sys

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
RAIZ = REPO / "lib"
IGNORED_PARTS = {"vendor", "32bit", "64bit"}
SOMA = re.compile(r"A_TickCount\s*\+")


def main():
    problemas = 0
    arquivos = 0
    for caminho in sorted(RAIZ.rglob("*.ahk")):
        if IGNORED_PARTS & set(caminho.parts):
            continue
        arquivos += 1
        rel = caminho.relative_to(REPO).as_posix()
        for numero, linha in enumerate(caminho.read_text(encoding="utf-8-sig").splitlines(), 1):
            if SOMA.search(linha.split(";", 1)[0]):
                print(f"ERRO: {rel}:{numero}: prazo por soma com A_TickCount "
                      f"(use A_TickCount - inicio >= timeout)")
                problemas += 1

    if problemas:
        print(f"{problemas} prazo(s) por soma em {arquivos} arquivo(s) de lib/.")
        return 1

    print(f"{arquivos} arquivos de lib/: todo prazo medido por decorrido.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
