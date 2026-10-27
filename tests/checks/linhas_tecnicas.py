"""Gate do log tecnico do MV.

Confere, por leitura textual dos cinco modulos de primitivas:

  1. o tipo de cada linha pertence ao vocabulario fechado de 14;
  2. todo tipo do vocabulario tem primitiva que o emite;
  3. `desfecho`, `prova`, `comando`, `motivo`, `tela_mudou` e `regiao` usam o
     vocabulario fechado (a regiao tambem aceita o retorno de
     `DescreverRegiao`/`DescreverRegioes`);
  4. observacao nao carrega campo de acao (`comando`, `tela_mudou`,
     `controles_antes`);
  5. `MV: ` e as funcoes de gravacao existem so em `lib/base/mv` e em
     `registro.ahk` — nenhuma tela, macro ou UI escreve linha tecnica.

Nao prova comportamento: prova que o vocabulario e a fronteira que o build nao
ve. O comportamento esta nos probes `registro`, `janelas`, `controles`,
`imagens`, `modulos` e `popups`.
"""
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
BASE_MV = RAIZ / "lib" / "base" / "mv"
REGISTRO = RAIZ / "lib" / "base" / "execucao" / "registro.ahk"
FORA_DO_MV = [RAIZ / "lib" / "telas", RAIZ / "lib" / "macros", RAIZ / "lib" / "ui"]

TIPOS = {
    "clique", "clique_texto", "clique_celula", "atalho",
    "texto", "texto_foco", "combo", "checkbox",
    "imagem", "tela", "janela_fora", "modulo", "modal", "fechamento",
}
ACOES = {"clique", "clique_texto", "clique_celula", "atalho",
         "texto", "texto_foco", "combo", "checkbox"}
OBSERVACOES = TIPOS - ACOES

DESFECHOS = {
    "tela": {"pronta", "nao_apareceu", "sumiu", "foco_recusado", "nao_estabilizou"},
    "janela_fora": {"fechou", "nao_fechou"},
    "imagem": {"achou", "prazo", "sumiu", "sem_foco", "arquivo_ausente"},
    "modulo": {"aberto", "fechado"},
    "modal": {"fechou", "ja_fechado", "botao_recusado", "nao_fechou"},
    "fechamento": {"voltou", "nao_voltou"},
}
PROVAS = {"nenhuma", "releitura", "assinatura"}
MOTIVOS = {"foco_recusado", "comando_recusado", "botao_ausente",
           "botao_desabilitado", "controle_desabilitado",
           "leitura_nao_casou", "parada"}
COMANDOS = {"ok", "falha"}
TELA_MUDOU = {"sim", "nao", "indefinido"}
PROIBIDOS_NA_OBSERVACAO = {"comando", "tela_mudou", "controles_antes"}
REGIAO = re.compile(r"^(client|\d+,\d+,\d+,\d+)$")
GRAVADORES = ("RegistrarTecnico", "RegistrarAcaoTecnica",
              "RegistrarObservacaoTecnica", "ConcluirAcaoTecnica")
CHAMADA = re.compile(r"\b(ConcluirAcaoTecnica|RegistrarObservacaoTecnica|RegistrarAcaoTecnica)\s*\(")
LITERAL = re.compile(r'"((?:[^"`]|`.)*)"')


def literais(texto):
    return LITERAL.findall(texto)


def argumentos(texto, inicio):
    """Argumentos da chamada cujo '(' esta em `inicio`, por virgula de topo."""
    nivel = 0
    args, atual, i = [], [], inicio
    while i < len(texto):
        c = texto[i]
        if c == '"':
            j = i + 1
            while j < len(texto):
                if texto[j] == "`":
                    j += 2
                    continue
                if texto[j] == '"':
                    j += 1
                    break
                j += 1
            atual.append(texto[i:j])
            i = j
            continue
        if c in "([":
            nivel += 1
            if nivel == 1 and not atual:
                i += 1
                continue
        elif c in ")]":
            nivel -= 1
            if nivel == 0:
                args.append("".join(atual).strip())
                return args
        elif c == "," and nivel == 1:
            args.append("".join(atual).strip())
            atual = []
            i += 1
            continue
        atual.append(c)
        i += 1
    return args


def pares_do_map(argumento):
    """('Map(' a, b, c) -> [(chave, valor)]."""
    if not argumento.startswith("Map("):
        return None
    partes = argumentos(argumento, 3)
    if len(partes) % 2:
        return None
    pares = []
    for i in range(0, len(partes), 2):
        chave = literais(partes[i])
        if not chave:
            return None
        pares.append((chave[0], partes[i + 1]))
    return pares


def pares_do_map_variavel(texto, argumento, posicao):
    """Map guardado numa variavel, com os campos condicionais que ela recebe.

    `dados := Map(...)` seguido de `dados["regiao"] := ...` e o mesmo que o Map
    literal do ponto de chamada, so que o campo condicional nao pode ser escrito
    num literal. Resolve so o nome simples; qualquer outra expressao continua
    sendo recusada.
    """
    nome = argumento.strip()
    if not re.fullmatch(r"[A-Za-z_]\w*", nome):
        return None
    contexto = funcao_de(texto, posicao)
    achado = re.search(r"\b" + re.escape(nome) + r"\s*:=\s*Map\(", contexto)
    if not achado:
        return None
    pares = pares_do_map("Map(" + contexto[achado.end():])
    if pares is None:
        return None
    atribuicoes = re.finditer(
        r"\b" + re.escape(nome) + r'\["([a-z_]+)"\]\s*:=\s*([^\n]+)', contexto)
    for atribuicao in atribuicoes:
        pares.append((atribuicao.group(1), atribuicao.group(2).strip()))
    return pares


def funcao_de(texto, posicao):
    """Trecho da funcao que contem `posicao` (para resolver variaveis)."""
    inicio = texto.rfind("\n}", 0, posicao)
    inicio = 0 if inicio < 0 else inicio
    fim = texto.find("\n}", posicao)
    fim = len(texto) if fim < 0 else fim
    return texto[inicio:fim]


def conferir_desfecho(tipo, valor, funcao, arquivo):
    achados = literais(valor)
    if not achados:
        # Valor e variavel: a atribuicao literal tem de existir na funcao.
        nome = valor.strip()
        achados = re.findall(r"\b" + re.escape(nome) + r'\s*:=\s*"([a-z_]+)"', funcao)
        if not achados:
            return [f"{arquivo}: desfecho de {tipo} nao e literal nem variavel atribuida"]
    erros = []
    for achado in achados:
        if achado not in DESFECHOS[tipo]:
            erros.append(
                f'{arquivo}: desfecho "{achado}" nao pertence a {tipo} '
                f"({', '.join(sorted(DESFECHOS[tipo]))})"
            )
    return erros


def conferir_prova(tipo, valor, arquivo):
    erros = []
    achados = literais(valor)
    if not achados:
        return [f"{arquivo}: prova de {tipo} nao e literal"]
    for achado in achados:
        if achado in PROVAS or achado == "imagem:":
            continue
        # Comparacao dentro da propria expressao (ex.: desfecho = "x" ? ...).
        if any(achado in valores for valores in DESFECHOS.values()):
            continue
        erros.append(f'{arquivo}: prova "{achado}" fora do vocabulario')
    return erros


def conferir_regiao(valor, arquivo):
    """A regiao so nasce de literal aceito ou de DescreverRegiao/DescreverRegioes."""
    achados = literais(valor)
    if achados:
        erros = []
        for achado in achados:
            if not REGIAO.fullmatch(achado):
                erros.append(
                    f'{arquivo}: regiao "{achado}" nao e client nem x1,y1,x2,y2')
        return erros
    if "DescreverRegiao(" in valor or "DescreverRegioes(" in valor:
        return []
    return [f"{arquivo}: regiao nao vem de literal nem de DescreverRegiao"]


def conferir_chamadas(erros, emitidos):
    for arquivo in sorted(BASE_MV.glob("*.ahk")):
        texto = arquivo.read_text(encoding="utf-8-sig")
        relativo = arquivo.relative_to(RAIZ)
        for achado in CHAMADA.finditer(texto):
            funcao = achado.group(1)
            # Definicao, nao chamada: as tres funcoes sao declaradas na coluna 0.
            if achado.start() == 0 or texto[achado.start() - 1] == "\n":
                continue
            args = argumentos(texto, achado.end() - 1)
            if not args:
                continue
            tipo = literais(args[0])
            if not tipo:
                # Repasse: `ConcluirAcaoTecnica` chama `RegistrarAcaoTecnica(tipo, ...)`.
                # O tipo ja foi conferido no ponto de chamada.
                continue
            tipo = tipo[0]
            emitidos.add(tipo)
            if tipo not in TIPOS:
                erros.append(f'{relativo}: tipo "{tipo}" fora do vocabulario fechado')
                continue

            if funcao == "ConcluirAcaoTecnica":
                if tipo not in ACOES:
                    erros.append(f"{relativo}: acao {tipo} nao esta na familia de acao")
                if len(args) < 3:
                    continue
                # `resultado["ok"]` e leitura de retorno, nao motivo.
                sem_indices = re.sub(r"\[[^\]]*\]", "", args[2])
                for motivo in literais(sem_indices):
                    if motivo and motivo not in MOTIVOS:
                        erros.append(f'{relativo}: motivo "{motivo}" fora do vocabulario')
                continue

            if tipo not in OBSERVACOES:
                erros.append(f"{relativo}: {funcao} emite tipo de acao ({tipo})")
            if len(args) < 2:
                erros.append(f"{relativo}: {funcao} de {tipo} sem Map de dados")
                continue
            pares = pares_do_map(args[1])
            if pares is None:
                pares = pares_do_map_variavel(texto, args[1], achado.start())
            if pares is None:
                erros.append(f"{relativo}: dados de {tipo} nao sao Map literal")
                continue
            chaves = [chave for chave, _ in pares]
            for chave in chaves:
                if chave in PROIBIDOS_NA_OBSERVACAO:
                    erros.append(f"{relativo}: observacao {tipo} carrega campo de acao ({chave})")
            contexto = funcao_de(texto, achado.start())
            if "desfecho" in chaves:
                valor = dict(pares)["desfecho"]
                erros.extend(conferir_desfecho(tipo, valor, contexto, relativo))
                if "regiao" in chaves and literais(valor) == ["arquivo_ausente"]:
                    erros.append(
                        f"{relativo}: imagem arquivo_ausente nao pode ter regiao")
            else:
                erros.append(f"{relativo}: observacao {tipo} sem desfecho")
            if "prova" in chaves:
                erros.extend(conferir_prova(tipo, dict(pares)["prova"], relativo))
            else:
                erros.append(f"{relativo}: observacao {tipo} sem prova")
            if "regiao" in chaves:
                erros.extend(conferir_regiao(dict(pares)["regiao"], relativo))


def conferir_vocabulario_fixo(erros):
    texto = (BASE_MV / "janelas.ahk").read_text(encoding="utf-8-sig")
    for valor in literais(" ".join(re.findall(r'"tela_mudou",\s*[^\n]+', texto))):
        if valor not in TELA_MUDOU:
            erros.append(f'janelas.ahk: tela_mudou "{valor}" fora do vocabulario')
    trecho = texto[texto.find("TelaMudou("):]
    trecho = trecho[: trecho.find("\n}")]
    for retorno in re.findall(r'return\s+"([a-z_]+)"', trecho):
        if retorno not in TELA_MUDOU:
            erros.append(f'janelas.ahk: TelaMudou devolve "{retorno}" fora do vocabulario')

    controles = (BASE_MV / "controles.ahk").read_text(encoding="utf-8-sig")
    trecho = controles[controles.find("ConcluirAcaoTecnica("):]
    trecho = trecho[: trecho.find("\n}")]
    for atribuicao in re.findall(r'dados\["comando"\]\s*:=\s*([^\n]+)', trecho):
        for valor in literais(atribuicao):
            if valor not in COMANDOS:
                erros.append(f'controles.ahk: comando "{valor}" fora do vocabulario')


def conferir_fronteira(erros):
    texto = REGISTRO.read_text(encoding="utf-8-sig")
    if '"MV: "' not in texto:
        erros.append("registro.ahk: prefixo \"MV: \" nao esta em RegistrarTecnico")
    for arquivo in (RAIZ / "lib").rglob("*.ahk"):
        if arquivo == REGISTRO or BASE_MV in arquivo.parents:
            continue
        conteudo = arquivo.read_text(encoding="utf-8-sig")
        relativo = arquivo.relative_to(RAIZ)
        if '"MV: "' in conteudo:
            erros.append(f'{relativo}: grava prefixo "MV: " fora das primitivas')
        for gravador in GRAVADORES:
            if re.search(r"\b" + gravador + r"\s*\(", conteudo):
                erros.append(f"{relativo}: chama {gravador} fora das primitivas")
    for pasta in FORA_DO_MV:
        if not pasta.exists():
            continue
        for arquivo in pasta.rglob("*"):
            if arquivo.suffix not in {".ahk", ".html", ".js", ".css"}:
                continue
            if '"MV: "' in arquivo.read_text(encoding="utf-8-sig", errors="replace"):
                erros.append(f'{arquivo.relative_to(RAIZ)}: grava prefixo "MV: " na tela/UI')


def main():
    erros = []
    emitidos = set()
    conferir_chamadas(erros, emitidos)
    conferir_vocabulario_fixo(erros)
    conferir_fronteira(erros)
    imagens = (BASE_MV / "imagens.ahk").read_text(encoding="utf-8-sig")
    if "DescreverRegiao(" not in imagens:
        erros.append("imagens.ahk: DescreverRegiao nao existe")
    for tipo in sorted(TIPOS - emitidos):
        erros.append(f"tipo {tipo} do vocabulario nao tem primitiva que o emita")
    for erro in erros:
        print("ERRO:", erro)
    if erros:
        print(f"{len(erros)} problema(s) no log tecnico do MV.")
        return 1
    print(f"OK: {len(TIPOS)} tipos, vocabulario fechado e log tecnico so em lib/base/mv.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
