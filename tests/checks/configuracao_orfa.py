r"""Gate das propriedades de `Configuracao` que nenhum consumidor lê.

Para cada membro gerado de `Configuracao`, exige que `lib/` ou `main.ahk` cite
`Configuracao.<Nome>` pelo menos uma vez.

O defeito que este gate existe para pegar é **chave morta com teste verde em
cima**. Foi encontrado em 2026-10-18 no item 14 da auditoria, que acusava
"`configuracao.ahk` com ~150 propriedades" — a accusation estava errada quanto ao
tamanho, mas o sintoma era real. Três membros eram gerados e nunca consumidos:

- `VerificacaoCliqueImagemMs`, criada em `80ebd08` junto com o retry de
  `ClicarEConferir`, ficou órfã em `2127b3a` quando o retry saiu. O parâmetro
  `prazoMs` mantinha o nome e o uso, mas trocava de sentido: era o teto do laço
  de cliques repetidos e virou a espera única pela imagem. A espera subiu de
  1000 ms para 12 s sem ninguém medir, e `tests/probes/configuracao.ahk`
  continuava verde affirmando que o valor era 1000 — prova de um número que não
  mudava nada.
- `ConfirmacaoEncerramentoFilhoMs` e `PastaTemporarios` sobraram da remoção da
  infraestrutura de filhos/temporários que `lib/base/mv/encerramento.ahk:153`
  já registra como código morto.

A bolsa plana não é o defeito: os prefixos por bloco já fazem o namespace
(`TextoMv*`, `TextoBaixa*`), o arquivo é gerado e ninguém edita 129 linhas à mão.
O defeito é que uma bolsa com 129 membros aceita um membro morto sem reclamar, e
o teste por cima do número morto é verde. Aninhar (`Configuracao.Textos.Mv.*`)
custaria mais de 800 call sites para a mesma informação.

**O que este gate não prova.** Ele prova que o nome é citado em algum lugar de
`lib/` ou `main.ahk`, não que o valor chegue onde importa: uma citação em código
morto, comentada ou inalcançável conta como consumidor. E ele **não** cobra
propriedade sem marcador de texto, que é outro assunto e tem o próprio gate
(`marcadores_texto.py`).

**Consumo dentro do próprio arquivo gerado.** O gerador compõe membros: `CaminhoLogIntegridade`
lê `ArquivoLogIntegridade`, e `PastaLogs`/`CaminhoUi` leem `PastaTrabalho`/`PastaAplicacao`.
Contar só `lib/` reprovaria essas quatro por um falso positivo. A checagem então
é por **fecho**: começa dos membros citados fora do arquivo gerado e propaga
pelos membros que esses citam, até não mudar mais. O limite declarado é o ciclo:
dois membros mortos que só se citam um ao outro nunca são semeados e continuam
órfãos, que é o resultado correto.

**Escopo escolhido.** Só `lib/` e `main.ahk`. `tests/` fica de fora de propósito:
as 124 ocorrências de `A_Temp "\Praxis"` nos probes são a convenção de scratch
dos probes, e o nome da pasta saiu de `configuracao.json` justamente para não ter
dois donos. Se um probe consumir `Configuracao.X`, isso não supre a ausência de um
consumidor de produção.

A fonte lida é `lib/base/configuracao.ahk`, o arquivo gerado, porque é ele que
nomeia a propriedade que o código consome. A sincronia entre o JSON e o arquivo
gerado é de `tools/gerar-configuracao.ps1 -Check`.

Sai com 1 se algum membro gerado não tiver consumidor; 0 se todos tiverem.

Uso: python tests/checks/configuracao_orfa.py
"""

import pathlib
import re
import sys

sys.dont_write_bytecode = True

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
CONFIGURACAO = REPO / "lib" / "base" / "configuracao.ahk"
LIB = REPO / "lib"
MAIN = REPO / "main.ahk"

# `static Nome => ...` (expressão) e `static Nome := ...` (atribuição, o Map de
# caminhos). Ambos são membros consumíveis; o que não é membro é o cabeçalho.
MEMBRO = re.compile(r"^\s+static\s+(\w+)\s*(?:=>|:=)")
CONSULTA = re.compile(r"Configuracao\.(\w+)")

# Órfão declarado e mantido de propósito. A chave não é removida porque a
# moldura da janela ainda vai ser trocada, e apagar a chave junto com a troca
# misturaria duas mudanças. O motivo fica visível aqui, não num ignore genérico.
PERMITIDAS = {
    "LarguraMinimaJanela":
        "Mantida pela decisao 2.11 (.agents/decisoes-arquitetura.md:2140); "
        "a chave e a validacao do gerador ficam para nao misturar a remocao "
        "da chave com a troca da moldura.",
}


def membros_gerados():
    """Nome -> membros que ele cita, lendo o arquivo gerado."""
    encontrados = {}
    for linha in CONFIGURACAO.read_text(encoding="utf-8").splitlines():
        achado = MEMBRO.match(linha)
        if achado:
            encontrados[achado.group(1)] = set(CONSULTA.findall(linha))
    return encontrados


def alvos_consumidores():
    """Arquivos cujo texto vale como consumidor de produção."""
    arquivos = sorted(p for p in LIB.rglob("*.ahk") if p != CONFIGURACAO)
    if MAIN.exists():
        arquivos.append(MAIN)
    return arquivos


def vivos_por_fecho(membros, citados_fora):
    """Propaga de fora para dentro: um membro vivo torna vivos os que ele cita.

    Itera até estabilizar, porque o gerador compõe em mais de um degrau
    (`CaminhoLogIntegridade` -> `PastaLogs` -> `PastaTrabalho`).
    """
    vivos = {nome for nome in membros if nome in citados_fora}
    mudou = True
    while mudou:
        mudou = False
        for nome in list(vivos):
            for citado in membros.get(nome, ()):
                if citado in membros and citado not in vivos:
                    vivos.add(citado)
                    mudou = True
    return vivos


def main():
    if not CONFIGURACAO.exists():
        print(f"ERRO: {CONFIGURACAO} nao existe; rode o gerador antes.")
        return 1

    membros = membros_gerados()
    if not membros:
        print("ERRO: nenhum membro estatico lido de configuracao.ahk.")
        return 1

    citados_fora = set()
    for caminho in alvos_consumidores():
        citados_fora |= set(CONSULTA.findall(caminho.read_text(encoding="utf-8")))

    vivos = vivos_por_fecho(membros, citados_fora)
    orfas = [nome for nome in membros if nome not in vivos]
    permitidas = [nome for nome in orfas if nome in PERMITIDAS]
    efetivas = [nome for nome in orfas if nome not in PERMITIDAS]
    for nome in efetivas:
        print(f"ERRO: {nome} e gerado em configuracao.ahk e nenhum consumidor de "
              "lib/ ou main.ahk cita Configuracao." + nome + ".")
    print(f"{len(membros)} membro(s) gerado(s): "
          f"{len(membros) - len(orfas)} com consumidor, {len(efetivas)} orfa(s), "
          f"{len(permitidas)} permitida(s).")
    return 1 if efetivas else 0


if __name__ == "__main__":
    sys.exit(main())
