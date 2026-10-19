"""Guard de prazo por decorrido com protecao de wraparound.

`A_TickCount` no AutoHotkey e int32 e zera depois de ~49,7 dias de maquina
ligada. Um prazo escrito como `A_TickCount + timeout` vira, depois da virada,
um prazo negativo - ou seja, espera de zero, sem erro visivel. A armadilha
esta registrada no `AGENTS.md` da V2 e a decisao 1.34 ja a corrigiu em
`lib/telas/tiss_xml/partes.ahk`, que mede por decorrido.

A forma `A_TickCount - inicio >= timeout` resolve a soma, mas ainda sofre
wraparound: se `inicio` for lido perto do zeramento, a diferenca fica
negativa e a espera nunca expira. A forma correta e
`(A_TickCount - inicio) & 0xFFFFFFFF >= timeout`, que normaliza a diferenca
para uint32 antes da comparacao.

Este guard reprova quando acha `A_TickCount +` ou `A_TickCount -` sem
`& 0xFFFFFFFF` em codigo de `lib/`, fora de comentario.

Uso: python tests/checks/prazos_decorrido.py
"""

import pathlib
import re
import sys

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
RAIZ = REPO / "lib"
IGNORED_PARTS = {"vendor", "32bit", "64bit"}
SOMA = re.compile(r"A_TickCount\s*\+")
# subtracao sem o normalizador para uint32
SUBTRACAO_NUA = re.compile(r"A_TickCount\s*-\s*\w+(?![^;\n]*&\s*0xFFFFFFFF)")


def main():
    problemas = 0
    arquivos = 0
    for caminho in sorted(RAIZ.rglob("*.ahk")):
        if IGNORED_PARTS & set(caminho.parts):
            continue
        arquivos += 1
        rel = caminho.relative_to(REPO).as_posix()
        for numero, linha in enumerate(caminho.read_text(encoding="utf-8-sig").splitlines(), 1):
            codigo = linha.split(";", 1)[0]
            if SOMA.search(codigo):
                print(f"ERRO: {rel}:{numero}: prazo por soma com A_TickCount "
                      f"(use (A_TickCount - inicio) & 0xFFFFFFFF >= timeout)")
                problemas += 1
            elif SUBTRACAO_NUA.search(codigo):
                print(f"ERRO: {rel}:{numero}: prazo por subtracao sem normalizacao para uint32 "
                      f"(use (A_TickCount - inicio) & 0xFFFFFFFF >= timeout)")
                problemas += 1

    if problemas:
        print(f"{problemas} prazo(s) inseguro(s) em {arquivos} arquivo(s) de lib/.")
        return 1

    print(f"{arquivos} arquivos de lib/: todo prazo medido por decorrido e normalizado para uint32.")
    return 0


if __name__ == "__main__":
    sys.exit(main())