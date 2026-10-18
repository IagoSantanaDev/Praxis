"""Gate dos marcadores `{...}` dos textos de operador.

Para cada texto da configuração que declara marcador, exige que o marcador
apareça no corpo da função que consome `Configuracao.<Texto>`.

O defeito que este gate existe para pegar é **falha silenciosa**: quem renomeia
`{quantidade}` para `{total}` em `lib/base/configuracao.json` e esquece o call
site produz texto com `{total}` literal, que vai para o log da tela e para o
`fim` sem nenhuma mensagem de erro. É a mesma classe já registrada em 1.48
(`EnviarTexto` sem conferência) e 1.64 (imagem cujo nome não prova o que diz).

Por que o escopo é a **função** e não a expressão: em
`baixa_documentos/auxiliares.ahk:260-262` o encadeamento fica em linhas
separadas (`resumo := StrReplace(resumo, "{recebidas}", ...)`), então dois dos
três marcadores ficam fora da expressão que nomina o texto. Escopo por
expressão reprovaria a árvore sem defeito nenhum.

**Limite declarado.** Marcador com o mesmo nome usado por outro texto **da mesma
função** pode mascarar o esquecimento: o gate vê o nome em algum lugar do corpo
e não distingue de qual texto. Para reduzir o risco, o nome do marcador é
contado por função, e não por arquivo.

**O que este gate não prova.** Ele confere que o marcador citado existe no
código, não que o valor trocado é o certo: `{conta}` recebendo o convênio passa.
Quem prova o valor é o probe do macro, e quem prova o texto na tela do operador
é a rodada no MV.

A fonte lida é `lib/base/configuracao.ahk`, o arquivo gerado, porque é ele que
nomeia a propriedade que o código consome. A sincronia entre o JSON e o arquivo
gerado é de `tools/gerar-configuracao.ps1 -Check`.

Sai com 1 se algum marcador declarado não for citado; 0 se todos forem.

Uso: python tests/checks/marcadores_texto.py
"""

import pathlib
import re
import sys

sys.dont_write_bytecode = True

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
CONFIGURACAO = REPO / "lib" / "base" / "configuracao.ahk"
LIB = REPO / "lib"

PROPRIEDADE = re.compile(r'^\s*static\s+(\w+)\s*=>\s*"((?:[^"\\]|\\.)*)"\s*$')
MARCADOR = re.compile(r"\{[A-Za-z_][A-Za-z0-9_]*\}")
# Função de topo do projeto: nome na coluna 0, fecha na coluna 0.
INICIO_DE_FUNCAO = re.compile(r"^(\w+)\s*\(")
FECHO_DE_BLOCO = re.compile(r"^\}")


def textos_com_marcador():
    """Nome da propriedade -> marcadores declarados, lendo o arquivo gerado."""
    encontrados = {}
    for linha in CONFIGURACAO.read_text(encoding="utf-8").splitlines():
        achado = PROPRIEDADE.match(linha)
        if not achado:
            continue
        marcadores = set(MARCADOR.findall(achado.group(2)))
        if marcadores:
            encontrados[achado.group(1)] = marcadores
    return encontrados


def corpos_de_funco(caminho):
    """Corpo de cada função de topo do arquivo, como texto único."""
    linhas = caminho.read_text(encoding="utf-8").splitlines()
    corpos = []
    inicio = None
    for indice, linha in enumerate(linhas):
        if inicio is None:
            if INICIO_DE_FUNCAO.match(linha):
                inicio = indice
        elif FECHO_DE_BLOCO.match(linha):
            corpos.append("\n".join(linhas[inicio:indice + 1]))
            inicio = None
    return corpos


def main():
    if not CONFIGURACAO.exists():
        print(f"ERRO: {CONFIGURACAO} nao existe; rode o gerador antes.")
        return 1

    textos = textos_com_marcador()
    if not textos:
        print("ERRO: nenhum texto com marcador lido de configuracao.ahk.")
        return 1

    arquivos = sorted(p for p in LIB.rglob("*.ahk") if p != CONFIGURACAO)
    corpos_por_arquivo = {p: corpos_de_funco(p) for p in arquivos}

    erros = 0
    sem_consumidor = 0
    for nome, declarados in sorted(textos.items()):
        citados = set()
        consumidores = []
        for caminho, corpos in corpos_por_arquivo.items():
            referencia = f"Configuracao.{nome}"
            for corpo in corpos:
                if referencia not in corpo:
                    continue
                citados |= set(MARCADOR.findall(corpo))
                if caminho not in consumidores:
                    consumidores.append(caminho)

        if not consumidores:
            sem_consumidor += 1
            print(f"AVISO: {nome} declara {', '.join(sorted(declarados))} "
                  "e nenhum arquivo de lib/ consome.")
            continue

        faltando = declarados - citados
        if faltando:
            erros += 1
            onde = ", ".join(str(c.relative_to(REPO)) for c in consumidores)
            print(f"ERRO: {nome} declara {', '.join(sorted(faltando))} e o "
                  f"consumidor ({onde}) nao cita esse marcador.")
    print(f"{len(textos)} texto(s) com marcador: "
          f"{len(textos) - erros - sem_consumidor} conferido(s), "
          f"{erros} com marcador ausente, {sem_consumidor} sem consumidor.")
    return 1 if erros else 0


if __name__ == "__main__":
    sys.exit(main())