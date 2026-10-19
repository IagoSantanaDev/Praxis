"""Guard: Critical nao pode envolver a chamada ao macro em ExecutarMacroAgendado.

A thread da macro precisa ser interrompivel pelo atalho de parada (F3) e
pela mensagem parar_macro. Se Critical cobrir ExecutarMacro, o macro roda
sem interrupcao e a parada deixa de funcionar (PRD: F3 nao interrompe o
macro em execucao, decisao A).

Este guard reprova se encontrar Critical antes da chamada de ExecutarMacro
dentro de ExecutarMacroAgendado, sem Critical "Off" entre eles. Critical
fica permitido ao redor da finalizacao (FinalizarMacro, callbackConclusao).

Uso: python tests/checks/critical_macro.py
"""

import pathlib
import re
import sys

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
ARQUIVO = REPO / "lib" / "infra" / "execucao_macro.ahk"


def main():
    texto = ARQUIVO.read_text(encoding="utf-8-sig")
    linhas = texto.splitlines()

    # Encontra ExecutarMacroAgendado
    inicio = None
    for i, linha in enumerate(linhas):
        if "ExecutarMacroAgendado" in linha and "{" in linha:
            inicio = i
            break
    if inicio is None:
        print("ERRO: ExecutarMacroAgendado nao encontrada")
        return 1

    # Procura Critical e ExecutarMacro dentro da funcao
    profundidade = 0
    critical_antes_macro = False
    macro_visto = False
    critical_off_antes_macro = False
    em_funcao = False
    for i in range(inicio, len(linhas)):
        linha = linhas[i]
        # Conta chaves para saber quando sai da funcao
        sem_comentario = linha.split(";", 1)[0]
        if "{" in sem_comentario:
            profundidade += sem_comentario.count("{")
        if "}" in sem_comentario:
            profundidade -= sem_comentario.count("}")
            if profundidade <= 0 and i > inicio:
                break

        codigo = linha.strip()
        if codigo.startswith("Critical") and "Off" not in codigo:
            if not macro_visto:
                critical_antes_macro = True
        if "ExecutarMacro(entrada" in codigo or "ExecutarMacro (entrada" in codigo:
            macro_visto = True
        if codigo.startswith('Critical "Off"') or codigo.startswith("Critical Off"):
            if not macro_visto:
                critical_off_antes_macro = True

    problemas = 0
    if critical_antes_macro:
        print("ERRO: Critical ligado antes da chamada ao macro em "
              "ExecutarMacroAgendado. Isso impede F3 de interromper a "
              "execucao (PRD: F3 nao interrompe o macro).")
        problemas += 1

    if problemas:
        print(f"{problemas} violacao(oes) encontrada(s).")
        return 1

    print("OK: Critical nao envolve a chamada ao macro em ExecutarMacroAgendado.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
