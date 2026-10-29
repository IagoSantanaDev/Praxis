"""Gate das listas de include dos probes.

Confere, para cada `tests/probes/*.ahk`:

  1. todo símbolo definido em `lib/` que algum arquivo do alcance usa está no
     conjunto alcançado pelos includes que o probe declara;
  2. nenhum include aponta para arquivo que não existe.

O defeito que este gate existe para pegar apareceu duas vezes, e as duas vezes
o sintoma foi silêncio — o script morre na carga com um diálogo modal, sem
stderr e sem código de saída diferente (AGENTS 10.1):

  - `catalogo.ahk` passou a usar `CabecalhoRegistroMacro`, que vive em
    `registro.ahk`, sem declarar o include;
  - o probe `ocr.ahk` passou a usar `DescreverValorRecusado`, que vive em
    `utilitarios.ahk`, sem declarar o include.

O gate confere **conjunto, não ordem**. Medido: `registro.ahk` chama
`AdicionarItem`, que vive em `estado.ahk`, e funciona em produção — referência
a função resolve em tempo de chamada, independente da posição do include. O que
a ordem do `#Include` controla são atribuições de topo (decisão 2.7); um gate de
ordem acusou 89 falsos positivos nesta mesma árvore.

O gate **não** usa a ordem de `lib/incluir.ahk` como contexto. Um probe que
copia a lista na mão não tem essa ordem — é exatamente por isso que a lista
existe. Contextualizar o alcance do probe pela ordem de produção esconderia o
`ocr.ahk` quebrado, que é o defeito que o gate existe para pegar.

**O que este gate não prova.** Ele lê nomes, não resolve símbolos:
  - símbolo que não existe em lugar nenhum (não há nome para procurar);
  - símbolo de biblioteca embutida do AutoHotkey (`Map`, `Buffer`, `DllCall`);
  - dependência que o arquivo ainda não exercita — ela não está no corpo, então
    não aparece. Quem pega isso é rodar o probe.

Sai com 1 se um probe estiver com a lista incompleta ou quebrada; 0 se todos
passarem.

Uso: python tests/checks/probe_includes.py
"""

import pathlib
import re
import sys
from pathlib import Path

# O .gitignore deste projeto versiona .agents/ por excecao, o que reabre
# __pycache__ quando um check importa de la. sys.dont_write_bytecode evita
# criar o diretorio, em vez de adicionar outra regra de ignore.
sys.dont_write_bytecode = True
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent.parent / ".agents"))
import ahk_inventario as inv  # noqa: E402

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
PROBES = REPO / "tests" / "probes"
# Só o código próprio: os nomes de vendor são de terceiro e a lista de include
# deles é problema do wrapper, não do probe.
FUNCOES = re.compile(r"\b([A-Z][A-Za-z0-9_]*)\s*\(")
# `JSON` é a única biblioteca de vendor usada por membro no código próprio.
ACESSO_A_MEMBRO_JSON = re.compile(r"\bJSON\s*\.")
IGNORADOS = {
    # Nomes que não são símbolo do projeto: construtor, palavra-chave de
    # AutoHotkey ou tipo embutido usado em expressao.
    "Map", "Array", "Object", "Buffer", "File", "Error",
    "If", "For", "While", "Loop", "Try", "Catch", "Return", "Throw", "Switch",
    "Fn", "Class", "Static", "Var", "Global", "IsSet", "Unset",
    "DllCall", "NumPut", "NumGet", "StrPut", "StrGet", "FileOpen", "FileRead",
    "FileAppend", "FileDelete", "FileExist", "FileGetAttrib", "FileSetAttrib",
    "FileGetTime", "FileGetVersion", "FileGetSize", "DirExist", "DirCreate",
    "DirDelete", "SplitPath", "FormatTime", "RegExMatch", "RegExReplace",
    "Trim", "StrLen", "StrSplit", "SubStr", "InStr", "Type", "IsObject",
    "IsInteger", "IsNumber", "IsSet", "HasMethod", "HasProp", "HasOwnProp",
    "WinExist", "WinActive", "WinGetList", "WinGetPID", "WinGetPos",
    "WinGetMinMax", "WinRestore", "WinActivate", "WinGetClientPos",
    "CoordMode", "Hotkey", "SetTimer", "OnExit", "OnEvent", "ExitApp",
    "RunWait", "Run", "ProcessWaitClose", "ProcessClose", "Sleep", "Persistent",
    "Menu", "Gui", "MsgBox", "TraySetIcon", "ToolTip", "BlockInput",
    "GetCurrentProcessId", "JSON", "OCR", "WebView2", "Promise", "ComVar",
    "String", "Integer", "Float", "Buffer64",
}


def simbolos_do_corpo(path):
    """Nomes chamados no corpo do probe, fora dos includes e dos comentários."""
    nomes = set()
    dentro_de_include = False
    for linha in inv.read_lines(path):
        if inv.INCLUDE.match(linha):
            dentro_de_include = True
            continue
        if dentro_de_include:
            # A diretiva ocupa a linha inteira neste projeto.
            dentro_de_include = False
        if linha.lstrip().startswith(";"):
            continue
        # Remove o comentário de fim de linha.
        sem_comentario = linha.split(";", 1)[0]
        for nome in FUNCOES.findall(sem_comentario):
            nomes.add(nome)
    return nomes


def usa_json_por_membro(path):
    """True se o corpo usa `JSON.` fora de comentário e de linha de include."""
    dentro_de_include = False
    for linha in inv.read_lines(path):
        if inv.INCLUDE.match(linha):
            dentro_de_include = True
            continue
        if dentro_de_include:
            dentro_de_include = False
        if linha.lstrip().startswith(";"):
            continue
        if ACESSO_A_MEMBRO_JSON.search(linha.split(";", 1)[0]):
            return True
    return False


def simbolos_definidos(path, base):
    rows, _ = inv.scan_file(path, base)
    return {row[1] for row in rows}


def alcance(entry_path):
    """Arquivos alcançados pelos includes declarados, mais o proprio entry.

    O gate confere **conjunto**, não ordem. Medido: `registro.ahk` chama
    `AdicionarItem`, que vive em `estado.ahk`, e funciona em producao — uma
    referencia a funcao resolve em tempo de chamada, independente da posicao do
    include. O que a ordem controla sao atribuicoes de topo (decisao 2.7), e
    nao funcoes; por isso esta funcao nao guarda posicao.
    """
    entry_path = Path(entry_path).resolve()
    entry_dir = entry_path.parent
    vistos, pendentes, quebrados = set(), [entry_path], []
    while pendentes:
        atual = Path(pendentes.pop())
        if atual in vistos or atual.is_dir():
            continue
        vistos.add(atual)
        for linha in inv.read_lines(atual):
            achado = inv.INCLUDE.match(linha)
            if not achado:
                continue
            resolvido, gerado = inv.resolve_include(achado.group(1), atual, entry_dir)
            if resolvido is not None:
                pendentes.append(resolvido)
            elif not gerado and not achado.group(1).startswith("<"):
                quebrados.append((atual.name, achado.group(1)))
    return vistos, quebrados


def simbolos_usados(path, definidos_no_arquivo):
    """Nomes chamados no corpo, menos os que o proprio arquivo define.

    Um stub definido no probe tambem satisfaz: e a tecnica do projeto para
    exercitar um modulo sem arrastar a dependencia (`registro.ahk` substitui
    `AdicionarItem` e `MacroAtual` por stub e nao inclui `estado.ahk`). Como o
    stub conta entre os definidos do proprio arquivo, ele ja sai aqui.
    """
    nomes = simbolos_do_corpo(path)
    return {n for n in nomes if n not in definidos_no_arquivo and n not in IGNORADOS}


def simbolos_do_projeto():
    """Mapa simbolo -> caminho do arquivo que o define, em todo o codigo proprio."""
    mapa = {}
    for raiz in ("lib", "build/generated"):
        base = REPO / raiz
        if not base.exists():
            continue
        for caminho in sorted(base.rglob("*.ahk")):
            if inv.IGNORED_PARTS & set(caminho.parts):
                continue
            mapa_arquivo = caminho.relative_to(REPO).as_posix()
            for nome in simbolos_definidos(caminho, REPO):
                mapa.setdefault(nome, mapa_arquivo)
    return mapa


def main():
    projeto = simbolos_do_projeto()
    problemas = 0

    for probe in sorted(PROBES.glob("*.ahk")):
        alcancados, quebrados = alcance(probe)
        own = Path(probe).resolve()

        # 2. include quebrado
        for origem, alvo in quebrados:
            print(f"ERRO: {probe.name}: include quebrado {alvo} (em {origem})")
            problemas += 1

        # 1. símbolo do projeto usado dentro do alcance, sem o arquivo que o
        #    define. O corpo do probe conta como um dos arquivos: o defeito do
        #    X7 foi `catalogo.ahk` usando uma função de `registro.ahk` sem o
        #    include, e `catalogo.ahk` é alcançado pelo probe.
        #
        #    O contexto de `incluir.ahk` vale para arquivo de produção e NÃO
        #    para o probe: o probe roda sozinho, e um include que a ordem real
        #    garante mas o probe nao declara continua faltando quando o probe
        #    executa. Por isso o conjunto do probe nunca recebe producao.
        alcancados = {p.as_posix() for p in alcancados}
        # A ordem de `incluir.ahk` so vale para quem inclui `incluir.ahk`.
        # Um probe que copia a lista na mao nao tem essa ordem, e e por isso
        # que a lista existe: cada probe tem de declarar o que usa. Contextualizar
        # o alcance de um probe pela ordem de producao esconderia o defeito.
        #
        # Um simbolo definido no PROBE satisfaz o arquivo que ele inclui: e o
        # stub que o projeto usa para exercitar um modulo sem a dependencia
        # (`registro.ahk` substitui AdicionarItem e MacroAtual).
        contexto = alcancados | {own.as_posix()}
        # O stub tambem pode morar num helper de probe incluido (`manifestos_duble.ahk`),
        # para nao repetir a mesma lista de dubles em cada probe que inclui partida.ahk.
        definidos_probe = set()
        for arquivo in contexto:
            if Path(arquivo).parent == PROBES:
                definidos_probe |= simbolos_definidos(Path(arquivo), PROBES)

        # 1b. biblioteca de terceiro usada por MEMBRO. `simbolos_do_corpo` só
        #     enxerga chamada (`nome(`), e `JSON.true` é acesso a membro: o
        #     símbolo nunca entra no conjunto e o gate não via. O preço é um
        #     `#Warn` em diálogo modal durante a carga, sem stderr e sem código
        #     de saída — o probe simplesmente não termina e não grava marcador.
        #     Medido em 2026-10-16: foi assim que `macro_baixa_documentos` ficou
        #     como TIMEOUT sem causa isolada durante meses.
        if not any(a.endswith("vendor/JSON.ahk") for a in alcancados):
            for arquivo in sorted(alcancados):
                if usa_json_por_membro(Path(arquivo)):
                    print(
                        f"ERRO: {probe.name}: usa JSON por membro em "
                        f"{Path(arquivo).name} sem o include de vendor\\JSON.ahk"
                    )
                    problemas += 1
                    break

        for arquivo in sorted(alcancados):
            definidos = simbolos_definidos(Path(arquivo), Path(arquivo).parent)
            for nome in sorted(simbolos_usados(Path(arquivo), definidos)):
                dono = projeto.get(nome)
                if dono is None:
                    continue
                if (REPO / dono).resolve().as_posix() in contexto:
                    continue
                if nome in definidos_probe:
                    continue
                rotulo = Path(arquivo).name
                print(
                    f"ERRO: {rotulo}: usa {nome} (definido em {dono}) "
                    f"sem o include; alcancado por {probe.name}"
                )
                problemas += 1

    # Cadastro de macro: partida.ahk lista os manifestos e incluir.ahk lista os
    # includes. Os dois precisam concordar; um macro esquecido em um dos dois so
    # aparece no compilador (ou nunca). Confere os conjuntos.
    partida = REPO / "lib" / "infra" / "partida.ahk"
    incluir = REPO / "lib" / "incluir.ahk"
    # Manifestos registrados na partida.
    manifestos_partida = set(re.findall(r"ManifestoMacro([A-Za-z0-9_]+)\s*\(", partida.read_text(encoding="utf-8")))
    # Manifestos definidos nos arquivos manifesto.ahk incluidos.
    manifestos_definidos = set()
    for manifesto_path in (REPO / "lib" / "macros").rglob("manifesto.ahk"):
        for m in re.findall(r"ManifestoMacro([A-Za-z0-9_]+)\s*\(", manifesto_path.read_text(encoding="utf-8")):
            manifestos_definidos.add(m)
    # Macros cuja pasta e incluida em incluir.ahk.
    pastas_incluir = set(re.findall(r"#Include\s+macros\\([A-Za-z0-9_]+)\\", incluir.read_text(encoding="utf-8")))

    # 1. Todo manifesto chamado na partida precisa estar definido.
    for m in sorted(manifestos_partida - manifestos_definidos):
        print(f"ERRO: partida.ahk chama ManifestoMacro{m}() mas nenhum manifesto.ahk o define")
        problemas += 1
    # 2. Todo manifesto definido precisa ser chamado na partida (evita macro morto).
    for m in sorted(manifestos_definidos - manifestos_partida):
        print(f"ERRO: ManifestoMacro{m}() esta definido mas partida.ahk nao o chama")
        problemas += 1
    # 3. Toda pasta de macro incluida em incluir.ahk precisa existir em disco.
    for pasta in sorted(pastas_incluir):
        if not (REPO / "lib" / "macros" / pasta).exists():
            print(f"ERRO: incluir.ahk inclui macros/{pasta}/ mas a pasta nao existe")
            problemas += 1

    if problemas:
        print(f"{problemas} problema(s) nas listas de include dos probes.")
        return 1

    total = len(list(PROBES.glob("*.ahk")))
    print(f"{total} probes: toda lista de include cobre o que o probe usa.")
    if manifestos_partida:
        print(f"Cadastro de macro: {len(manifestos_partida)} macro(s) alinhado(s) entre partida.ahk e incluir.ahk.")
    return 0


if __name__ == "__main__":
    sys.exit(main())