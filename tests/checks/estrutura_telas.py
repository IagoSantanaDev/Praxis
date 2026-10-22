"""Gate da fronteira fluxo/partes/auxiliares das telas.

Confere, para cada tela em lib/telas:

  1. toda funcao definida em fluxo.ahk tem chamador fora da pasta da tela em lib/;
  2. auxiliares.ahk nao chama funcao definida em partes.ahk nem em fluxo.ahk
     da mesma tela.

Leitura textual, de proposito: o projeto nao usa chamada dinamica para essas
funcoes. Nao prova comportamento; prova a fronteira que o build nao ve.
"""
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
TELAS = RAIZ / "lib" / "telas"
DEF = re.compile(r"^([A-Za-z_]\w*)\s*\(")


def linhas_de_codigo(caminho):
    for numero, linha in enumerate(
        caminho.read_text(encoding="utf-8-sig").splitlines(), 1
    ):
        if linha.lstrip().startswith(";"):
            continue
        if linha.lstrip().lower().startswith("#include"):
            continue
        yield numero, linha.split(";", 1)[0]


def definicoes(caminho):
    """Nome -> linha da assinatura. So funcoes de coluna 0."""
    if not caminho.exists():
        return {}
    nomes = {}
    for numero, linha in linhas_de_codigo(caminho):
        m = DEF.match(linha)
        if m and m.group(1) not in nomes:
            nomes[m.group(1)] = numero
    return nomes


def chamadas(caminho, alvos):
    """Nome -> [linhas] das chamadas, ignorando a linha da definicao."""
    definidas = definicoes(caminho)
    achados = {nome: [] for nome in alvos}
    for numero, linha in linhas_de_codigo(caminho):
        for nome in alvos:
            if numero == definidas.get(nome):
                continue
            if re.search(r"\b" + re.escape(nome) + r"\s*\(", linha):
                achados[nome].append(numero)
    return achados


def gate_fluxo():
    erros = []
    for tela in sorted(p for p in TELAS.iterdir() if p.is_dir()):
        fluxo = tela / "fluxo.ahk"
        if not fluxo.exists():
            continue
        for nome in definicoes(fluxo):
            achado = False
            for arquivo in (RAIZ / "lib").rglob("*.ahk"):
                if tela in arquivo.parents:
                    continue
                if chamadas(arquivo, {nome})[nome]:
                    achado = True
                    break
            if not achado:
                erros.append(
                    f"{fluxo.relative_to(RAIZ)}: {nome} nao tem chamador "
                    f"fora de {tela.relative_to(RAIZ)}"
                )
    return erros


def gate_auxiliares():
    erros = []
    for tela in sorted(p for p in TELAS.iterdir() if p.is_dir()):
        aux = tela / "auxiliares.ahk"
        if not aux.exists():
            continue
        partes = definicoes(tela / "partes.ahk")
        fluxo = definicoes(tela / "fluxo.ahk")
        altos = {**partes, **fluxo}
        if not altos:
            continue
        definidas_aux = definicoes(aux)
        alvos = set(altos) - set(definidas_aux)
        for nome, linhas in chamadas(aux, alvos).items():
            if not linhas:
                continue
            origem = "partes.ahk" if nome in partes else "fluxo.ahk"
            erros.append(
                f"{aux.relative_to(RAIZ)}:{','.join(map(str, linhas))}: "
                f"{nome} chama funcao de {origem} da mesma tela"
            )
    return erros


def main():
    erros = gate_fluxo() + gate_auxiliares()
    for erro in erros:
        print("ERRO:", erro)
    if erros:
        print(f"{len(erros)} problema(s) na fronteira fluxo/partes/auxiliares.")
        return 1
    print("OK: fluxo so com entradas; auxiliares sem chamada a partes/fluxo da mesma tela.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
