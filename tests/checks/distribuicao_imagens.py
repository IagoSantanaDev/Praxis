r"""Gate da lista de imagens do pacote em `docs/DISTRIBUTION.md`.

Confere que todo caminho `distribuicao` declarado nos blocos
`arquivos.imagens_*` de `lib/base/configuracao.json` aparece na lista de
conteúdo do pacote do documento, e que o documento não lista nenhum caminho de
imagem que a configuração não declare.

O defeito que este gate existe para pegar foi medido em 2026-10-19, no item 8 da
auditoria ("`docs/DISTRIBUTION.md` com a lista de imagens desatualizada"), e era
pior do que "faltava imagem":

- Das 28 entradas de configuração, **23 não apareciam** no documento.
- O documento listava **três arquivos que não existem em lugar nenhum** —
  `ImageSearch/baixa_consulta.png`, `ImageSearch/baixa_salvou.png` e
  `ImageSearch/mv_registro_salvou.png`. Conferido nos três lugares: zero
  ocorrências em `assets/`, zero no build. São nomes de uma nomenclatura antiga;
  hoje a configuração produz `mv_salvo.png`, não `baixa_salvou.png`.
- O parágrafo seguinte afirmava que as imagens de Baixa e Envio têm fonte em
  `assets/baixa_documentos/` e `assets/envio_documentos/`. **A pasta
  `assets/baixa_documentos/` não existe.**

Ou seja, o documento descrevia um pacote que o build não produz. Isso não
apareceu por um erro de digitação: as imagens entraram ao longo de muitos commits
e o documento não acompanhou, porque **ninguém conferia**. Por isso o gate é
bidirecional — só o caminho faltando não pegaria a entrada inventada, que foi o
lado que doía.

**Escopo.** Só o bloco de imagens. O resto da lista de conteúdo do documento
(`Praxis.exe`, `COPYRIGHT`, `LICENSE`, `NOTICE.md`,
`Praxis-build-manifest.json`, `WebView2Loader/…`, `docs/`) é conferido contra o
que o build copia, e fica de fora porque é texto estável. E o gate confere o
**nome** que a configuração declara, não o arquivo em disco: quem garante que a
fonte existe é `build-praxis.ps1:392-394`, que lança antes de copiar.

**O que este gate não prova.** Ele não confere o conteudo do pacote de verdade —
um build pode ser velho, ou a lista pode estar certa enquanto o `dist/` divergiu.
Quem prova o pacote é rodar o build e comparar com a pasta gerada.

Sai com 1 se a lista e a configuração divergirem em qualquer dos dois sentidos; 0
se batem.

Uso: python tests/checks/distribuicao_imagens.py
"""

import json
import pathlib
import re
import sys

sys.dont_write_bytecode = True

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
CONFIGURACAO = REPO / "lib" / "base" / "configuracao.json"
DOCUMENTO = REPO / "docs" / "DISTRIBUTION.md"

BLOCOS = (
    "imagens_baixa",
    "imagens_envio",
    "imagens_mv",
    "imagens_fechamento",
    "imagens_tiss_xml",
    "imagens_ffcv_remessa",
)

# `ImageSearch/mv_salvo.png` no documento. Aceita barra ou barra invertida, para
# o gate não reprovar por estilo de escrita.
IMAGEM_NO_DOC = re.compile(r"ImageSearch[/\\](\S+\.png)")


def declaradas():
    """Caminhos `distribuicao` da configuração, normalizados com `/`."""
    dados = json.loads(CONFIGURACAO.read_text(encoding="utf-8"))
    arquivos = dados.get("arquivos", {})
    achados = set()
    for bloco in BLOCOS:
        for entrada in arquivos.get(bloco, {}).values():
            destino = entrada["distribuicao"].replace("\\", "/")
            achados.add(destino.split("/")[-1])
    return achados


def listadas():
    """Nomes de imagem citados na lista de conteúdo do documento."""
    texto = DOCUMENTO.read_text(encoding="utf-8")
    return set(IMAGEM_NO_DOC.findall(texto))


def main():
    for caminho in (CONFIGURACAO, DOCUMENTO):
        if not caminho.exists():
            print(f"ERRO: {caminho} nao existe.")
            return 1

    esperadas = declaradas()
    if not esperadas:
        print(f"ERRO: nenhum caminho de imagem lido de {CONFIGURACAO.name}.")
        return 1

    achadas = listadas()
    faltando = sorted(esperadas - achadas)
    sobrando = sorted(achadas - esperadas)

    for nome in faltando:
        print(f"ERRO: {DOCUMENTO.name} nao lista ImageSearch/{nome}, que a "
              "configuracao declara como distribuicao.")
    for nome in sobrando:
        print(f"ERRO: {DOCUMENTO.name} lista ImageSearch/{nome}, que a "
              "configuracao nao declara. O build nao produz esse arquivo.")

    if not faltando and not sobrando:
        print(f"{len(esperadas)} imagem(ns) de distribuicao: a lista de "
              f"{DOCUMENTO.name} bate com a configuracao.")
    return 1 if (faltando or sobrando) else 0


if __name__ == "__main__":
    sys.exit(main())
