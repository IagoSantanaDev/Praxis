r"""Gate do contrato de relacoes entre a UI e o host AHK.

**O que este gate prova.** Que as duas pontas conhecem as mesmas chaves de
relacao e a mesma *forma* de cada uma:

- `so_quando_marcado`, `so_quando_valor` e `obrigatorio_quando_valor` como texto;
- `exige_quando`, `desligado_quando` e `ligado_quando` como lista;
- `exige_ao_menos_um` como lista macro-level, projetada para a UI.

**O que ele nao prova.** Comportamento. Achar a chave nos dois arquivos nao
garante que a tela aplica a regra nem que o host recusa o pedido invalido. Isso
e provado por `tests/probes/catalogo.ahk` (host) e `tests/ui_harness/driver.js`
(tela). O gate existe para pegar o modo de falha silencioso: uma chave
renomeada de um lado so, que a UI ignora sem erro e o host nunca recebe.

Sai com 1 se faltar chave, se a forma textual esperada nao estiver no arquivo ou
se aparecer uma chave de relacao fora da lista canonica.

Uso: python tests/checks/contrato_relacoes.py
"""

import pathlib
import re
import sys

sys.dont_write_bytecode = True

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
UI = REPO / "lib" / "ui" / "index.html"
AHK = REPO / "lib" / "infra" / "validacao_catalogo.ahk"
CATALOGO = REPO / "lib" / "infra" / "catalogo.ahk"

CHAVES = {
    "so_quando_marcado": "texto",
    "exige_quando": "lista",
    "desligado_quando": "lista",
    "ligado_quando": "lista",
    "so_quando_valor": "texto",
    "obrigatorio_quando_valor": "texto",
    "exige_ao_menos_um": "lista-macro",
}

CHAVE_RELACAO = re.compile(r"\b[a-z][a-z0-9]*(?:_[a-z0-9]+)*_quando(?:_valor)?\b")


def chaves_citadas(texto):
    chaves = set(CHAVE_RELACAO.findall(texto))
    chaves.update(re.findall(r"\bexige_ao_menos_um\b", texto))
    return chaves


def main():
    if not UI.exists() or not AHK.exists() or not CATALOGO.exists():
        print("ERRO: arquivo de contrato ausente; rode a partir do repositorio.")
        return 1

    ui = UI.read_text(encoding="utf-8")
    ahk = AHK.read_text(encoding="utf-8")
    catalogo = CATALOGO.read_text(encoding="utf-8")
    erros = []

    for chave in CHAVES:
        padrao = re.compile(rf"\b{re.escape(chave)}\b")
        if not padrao.search(ui):
            erros.append(f"{chave} nao aparece na UI")
        if not padrao.search(ahk):
            erros.append(f"{chave} nao aparece no AHK")

    if not re.search(r"Array\.isArray\(p\.ligado_quando\)", ui):
        erros.append("a UI nao valida ligado_quando com Array.isArray(p.ligado_quando)")
    if not re.search(r"if\s+!\(parametro\[chave\]\s+is\s+Array\)", ahk):
        erros.append("o AHK nao valida ligado_quando com parametro[chave] is Array")

    if not re.search(r"Array\.isArray\(macro\.exige_ao_menos_um\)", ui):
        erros.append("a UI nao valida exige_ao_menos_um com Array.isArray(macro.exige_ao_menos_um)")
    if not re.search(r'grupo\s*:=\s*manifesto\["exige_ao_menos_um"\]', ahk):
        erros.append("o AHK nao le manifesto[\"exige_ao_menos_um\"] para validar")
    if not re.search(r"if\s+!\(grupo\s+is\s+Array\)", ahk):
        erros.append("o AHK nao valida exige_ao_menos_um como lista")
    if "exige_ao_menos_um" not in catalogo:
        erros.append("CatalogoParaUI nao projeta exige_ao_menos_um")

    fora = sorted((chaves_citadas(ui) | chaves_citadas(ahk)) - set(CHAVES))
    if fora:
        erros.append("chave de relacao fora da lista canonica: " + ", ".join(fora))

    if erros:
        for erro in erros:
            print("ERRO: " + erro)
        return 1

    print("OK: contrato de relacoes UI/AHK com "
          f"{len(CHAVES)} chave(s) na mesma forma.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
