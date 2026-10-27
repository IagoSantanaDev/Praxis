r"""Gate das coordenadas de tela: nenhum literal fora de `constantes.ahk`.

Para cada arquivo de `lib/` que não seja um `constantes.ahk`, reprova um literal
de coordenada de tela: retângulo de quatro números, coordenada de
`ControlClick`/`Click` montada em texto, `Click(x, y)` com número ou
`ClicarNaCelula(janela, x, y)` com número.

O defeito que este gate existe para pegar é **geometria da tela escrita fora do
lugar onde ela mora**. Em RPA de tela fixa, coordenada é fato sobre um aplicativo
legado: ela vem do código aprovado de referência, é medida contra aquela estação e
só é revisável num lugar. Inline em `partes.ahk`, ela passa despercebida em code
review porque parece um número de negócio, e a correção passa a ter de ser caçada
em vez de feita no lugar certo.

**Estado medido em 2026-10-26 (revisão da decisão 2.18).** O `lib/` está
**limpo**: os retângulos de busca que restam vivem no `configuracao.json`
(`imagem.regioes`, emitido em `configuracao.ahk`, que este gate não lê) e a
faixa da base é calculada a partir de `AreaCliente`. O único array de quatro
números fora de `constantes.ahk` é `janelas.ahk:35`,
`[0, 0, largura, altura]`, que é **calculado** da janela e por isso não conta.
O gate entrou verde e serve de trava de regressão.

**Por que isto não é o mesmo que "resolver coordenadas fixas".** As coordenadas
continuam fixas, e continuam sem prova fora da estação de referência: não há
nenhum tratamento de DPI em `lib/` (medido: zero ocorrência de `DPI`, `Awareness`
ou `SetProcessDpi` em `lib/` e `main.ahk`), e a 2.18 registra que os números da
faixa e do sinal não foram medidos no MV. **Deixar o literal no JSON em vez de
inline não é a causa dessa exposição** — mover o mesmo número de arquivo não a
muda. O gate cobra onde o número mora, não o quanto ele é frágil.

**O que este gate não prova.** Ele não diz se a geometria está certa, e não lê
os retângulos do `configuracao.json` nem do `configuracao.ahk` gerado:
`sinal_ffcv` é um literal de quatro números e passa por morar fora de `lib/`.
Quem prova a geometria é a rodada no MV com o roteiro
visual, e nenhuma validação no MV foi feita. As quatro regras listadas são os
únicos formatos de coordenada conferidos: uma coordenada que apareça como soma,
`xBase + 15`, não é vista — o ponto é pegar o literal solto, não recalcular a
geometria.

Sai com 1 se algum literal de coordenada aparecer fora de `constantes.ahk`; 0 se
nenhum.

Uso: python tests/checks/coordenadas_tela.py
"""

import pathlib
import re
import sys

sys.dont_write_bytecode = True

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
LIB = REPO / "lib"

# Retangulo de quatro numeros: [x1, y1, x2, y2].
RETANGULO = re.compile(r"\[\s*-?\d+\s*,\s*-?\d+\s*,\s*-?\d+\s*,\s*-?\d+\s*\]")
# Coordenada montada em texto para ControlClick/ControlSend: "X120 Y45".
COORDENADA_TEXTO = re.compile(r'"X\s*-?\d+[^"]*Y\s*-?\d+')
# Clique com par de numeros. A lista e explicita porque `\bClick(` nao pega
# `MouseClick(` — antes do `Click` esta um caractere de palavra — e porque um
# `\w*Click(` pegaria tambem qualquer funcao que termine em `Click`, como
# `LerCampoPorClick(`.
CLIQUE_PAR = re.compile(r"(?:MouseClick|ControlClick|Click)\(\s*-?\d+\s*,\s*-?\d+")
# Clique de celula: `ClicarNaCelula(janela, x, y)`. O alvo nao pode ser conta-
# minado com a regra acima porque o nome nao termina em `Click(` e o primeiro
# argumento e a janela, nao um numero.
CLIQUE_CELULA = re.compile(r"ClicarNaCelula\(\s*[^,]+,\s*-?\d+\s*,\s*-?\d+")

REGRAS = (
    ("retangulo de area", RETANGULO),
    ("coordenada em texto", COORDENADA_TEXTO),
    ("par de coordenadas de clique", CLIQUE_PAR),
    ("clique de celula", CLIQUE_CELULA),
)


def arquivos_de_lib():
    """Arquivos de codigo de `lib/`, excluindo os que sao o destino do literal."""
    return sorted(p for p in LIB.rglob("*.ahk")
                  if p.name != "constantes.ahk" and p.name != "configuracao.ahk")


def main():
    erros = 0
    for caminho in arquivos_de_lib():
        for numero, linha in enumerate(
                caminho.read_text(encoding="utf-8").splitlines(), 1):
            codigo = linha.split(";", 1)[0]
            for nome, regra in REGRAS:
                achado = regra.search(codigo)
                if achado:
                    erros += 1
                    print(f"ERRO: {caminho.relative_to(REPO)}:{numero} tem "
                          f"{nome} fora de constantes.ahk: {achado.group(0).strip()}")
    print(f"{len(arquivos_de_lib())} arquivo(s) de lib/ conferido(s): "
          f"{erros} literal(is) de coordenada fora de constantes.ahk.")
    return 1 if erros else 0


if __name__ == "__main__":
    sys.exit(main())
