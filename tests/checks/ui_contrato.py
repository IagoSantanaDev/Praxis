"""Gate do contrato entre a interface e o AutoHotkey.

Confere, em `lib/ui/index.html`:
  1. nenhum nome de mensagem ou campo do contrato da V1 sobrou;
  2. todo nome do contrato da V3 está presente;
  3. as guardas de comportamento e os tratadores de mensagem exigidos existem;
  4. o bloco <script> passa no `node --check`, quando o node existe;
  5. o comportamento das guardas passa em `tests/ui_harness/rodar.py`, quando o
     Chrome existe.

Sai com 1 se uma checagem reprovar, 2 se o comportamento não puder ser provado por
falta de navegador, e 0 se todas as checagens forem provadas. O item 4 ainda é
pulável com aviso quando não há node.

Os itens 1 a 4 conferem NOME e EXISTÊNCIA, nunca comportamento: apagar a função
reprova, afrouxar a condição de dentro passa. Quem fecha essa lacuna é o item 5 —
o harness carrega o `index.html` de produção num Chrome headless, alimenta a tela
pelas mesmas mensagens que o AutoHotkey mandaria e afirma sobre o que a tela fez.
Sem Chrome, o comportamento fica por conta de alguém; por isso o aviso do item 5
é impresso e o gate avisa que nada foi provado, em vez de sair com "OK" mudo.

Uso: python tests/checks/ui_contrato.py
"""

import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

ALVO = pathlib.Path("lib/ui/index.html")
CONFIG = pathlib.Path("lib/base/configuracao.json")
JANELA = pathlib.Path("lib/infra/janela_ui.ahk")
HARNESS = pathlib.Path(__file__).resolve().parent.parent / "ui_harness" / "rodar.py"

# Nomes que a V1 usava e que a V3 decidiu trocar (registro 1.6, Anexo C, 1.10).
# Todos contam 0 ocorrências hoje, e está certo: são rede de segurança contra
# reintrodução. Reprovaram se alguém trouxer o nome velho de volta — medido.
PROIBIDOS = [
    "app_ready",
    "run_script",
    "stop_script",
    "shutdown_",
    "scriptId",
    "data.type",
    "action:",
    "case 'status'",
    "case 'log'",
    "case 'progress'",
    "progresso",
    "case 'done'",
    "case 'error'",
    "params:",
    "label:'",
    "hint:'",
    "v2.0.0",
    # Sem entrada própria, o `tipo` do manifesto virava o atributo `type` do
    # HTML: `FieldInputTemplates.default` era o que permitia isso. Rede contra
    # a reintrodução do fallback genérico (decisão 1.10).
    "FieldInputTemplates.default",
    "?? FieldInputTemplates",
    # Silêncio: estado desconhecido ignorado sem acusação deixava a tela
    # parecendo funcionando. Hoje `onEstado` acusa no log.
    "if (!def) return",
    # Sem template nem parâmetro desse tipo: seletor especulativo.
    "textarea",
    # Arraste nativo (`app-region`) sempre maximiza no duplo clique, que a
    # decisão D8 proíbe, e exige runtime WebView2 com ICoreWebView2Settings9.
    # O arraste é explícito por `arrastarJanela`; nenhuma dessas strings pode
    # voltar, nem em comentário.
    "app-region",
    "-webkit-app-region",
]
# Saíram daqui duas regras: `p.opcoes.map` e `script.parametros.length`. Elas
# protegiam a causa do select sem `opcoes` quebrar o renderForm, mas o código
# real quebra a linha (`const opts = p.opcoes` + `.map` na linha seguinte), então
# o literal nunca ocorria no arquivo: injetar o defeito com a quebra de linha
# igual à real passava, e só reprovava na forma que ninguém escreve. Regra que
# não pega o defeito é pior que nenhuma, porque ocupa o lugar da que pegaria.
# O que protege esse caso é `problemaNoManifesto`, provado pelo harness de
# comportamento (`tests/ui_harness/rodar.py`), que este gate executa.

# Guardas de comportamento não se provam por busca de texto: o gate exige que a
# função EXISTA, o que segura a linha de base contra apagamento. O que a função
# FAZ é provado pelo harness, chamado no fim de `main()`.
OBRIGATORIOS_GUARDA = [
    # Recusa manifesto inválido pelo nome do que falta, em vez de deixar o
    # painel em branco.
    "problemaNoManifesto",
    # Única regra de habilitação de Executar e Limpar campos; `setRunning`
    # reabilitava o botão sem checar macro selecionado nem manifesto válido.
    "podeExecutar",
    # Valida o `registro` recebido (mensagem ausente e nível fora do contrato).
    "onRegistro",
    # Valida o `fim` antes de desenhar: um item nulo lançava no meio do
    # `onFim` e deixava a tela travada em execução, sem sinal.
    "problemasDoFim",
    "problemaNoItemDoFim",
    # Catálogo novo zera a seleção; `current` ficava apontando para um macro
    # que saiu da lista e o Executar mandava um `macro_id` invisível.
    "limparSelecao",
    # Relações entre campos declaradas pelo manifesto. `problemaDeRelacao` é a
    # guarda das duas listas (`exige_quando`, `desligado_quando`) e
    # `campoPreenchido` é a leitura única do estado de um campo usada por todas —
    # sem ela, cada relação trataria checkbox e texto do seu jeito e um campo
    # desabilitado contaria como preenchido.
    "problemaDeRelacao",
    "campoPreenchido",
    # Relações por valor de select: `so_quando_valor` habilita o campo só
    # enquanto o select manda naquele valor, e `obrigatorio_quando_valor` o
    # torna obrigatório só ali. `partesDaRelacao` é a quebra do "id:valor" e
    # `campoObrigatorio` é a regra única de obrigatoriedade — sem ela,
    # `collectParams` continuaria lendo `p.obrigatorio` direto.
    "problemaDeValor",
    "partesDaRelacao",
    "campoObrigatorio",
]

# Tratadores de mensagem. Sem isto, renomear ou apagar um deles passa: o nome do
# contrato (`fim`, `estado`...) continua aparecendo em `case` e em comentário, e
# `node --check` não acusa chamada a função que não existe.
OBRIGATORIOS_TRATADORES = [
    "onCatalogo",
    "onEstado",
    "onFim",
]

# Peças de que as correções dependem. Renomear qualquer uma delas deixa o gate
# verde: a função vizinha que o gate exige continua lá, e as chamadas órfãs só
# falham em tempo de execução — o que `node --check` não vê. Medido em 2026-10-06:
# apagar `atualizarBotoes` (de onde a correção do `clearForm` depende) e `setRunning`
# (quem destrava a tela) passavam.
OBRIGATORIOS_TELA = [
    # Derivação única do estado de Executar, Limpar campos e Limpar log.
    "atualizarBotoes",
    # Único ponto que chama `setRunning`; destrava a tela no `fim` e trava no
    # clique de Executar.
    "setRunning",
    # Unico ponto que aplica a dependencia declarada no manifesto: campo que so
    # vale com outro checkbox marcado fica desabilitado, e valor de campo
    # inacessivel nao entra na execucao.
    "aplicarCamposCondicionados",
    # Par de `renderForm`: trocar um sem o outro deixa o painel vazio.
    "mostrarEstadoVazio",
    # Entrada do clique na sidebar; também onde o manifesto é recusado.
    "selectScript",
    # Desenha os campos a partir do manifesto já validado.
    "renderForm",
    # Único caminho de escrita no log; a rolagem e o teto de linhas moram aqui.
    "appendLog",
    # Botões de janela: cada um manda a mensagem do contrato. O que eles fazem
    # na janela real não se prova aqui — o harness confere o envelope e a
    # rodada no MV confere o efeito.
    "minimizarJanela",
    "fecharJanela",
    # Arraste explícito pelo cabeçalho; a guarda dos botões mora dentro dele.
    "arrastarJanela",
]

OBRIGATORIOS = [
    "parametros",
    "rotulo",
    "dica",
    "versao",
    # A chave do envelope nos dois sentidos. Sem isto o gate passa com a UI
    # lendo `data.type` ou mandando `{action: ...}`, e a tela abre morta sem
    # erro visível: foi o que quase aconteceu em 2026-10-05.
    "data.tipo",
    # Os valores vêm do bloco gerado; estas referências provam que a tela
    # continua consumindo o contrato compartilhado nas duas direções.
    "tipo: CONTRATO.mensagens.interface_pronta",
    "case CONTRATO.mensagens.catalogo:",
    "case CONTRATO.mensagens.estado:",
    "case CONTRATO.mensagens.registro:",
    "case CONTRATO.mensagens.fim:",
    "case CONTRATO.mensagens.etapa:",
    "CONTRATO.estados.",
    "CONTRATO.categorias_fim.",
    "CONTRATO.niveis_registro.",
    "CONTRATO.tipos_parametro.",
    # Catálogo vazio é o estado da primeira partida real (1.7: o primeiro
    # catálogo não tem macro). Sem o par título/linha, a tela mostra
    # "Nenhum macro selecionado" e o operador não distingue "ainda não há
    # macro" de "quebrou" — e a diferença muda o que ele faz a seguir.
    "Nenhum macro disponível ainda.",
    "Catálogo carregado sem macros.",
    # Conjunto de tipos aceitos, com entrada própria em `FieldInputTemplates`.
    # Sem ele, o `default` antigo transformava qualquer `p.tipo` em
    # `<input type=...>` e o navegador degradava um tipo inexistente para texto
    # sem dizer nada na tela. Declarado aqui porque é constante, não função.
    "TIPOS_PARAMETRO",
    # Botões de minimizar e fechar. O harness prova o clique e o envelope; o
    # hover é conferido só por texto — a cor real e o cursor são vistos na
    # rodada no MV, não em headless.
    "tipo: CONTRATO.mensagens.minimizar_janela",
    "tipo: CONTRATO.mensagens.fechar_janela",
    "tipo: CONTRATO.mensagens.arrastar_janela",
    'id="btn-minimize"',
    'id="btn-close"',
    ".win-btn:hover",
    ".win-btn-close:hover",
    # Arraste explícito e borda da janela sem moldura nativa. O gate segura
    # contra remoção; o efeito na janela só se prova no MV.
    "addEventListener('pointerdown', arrastarJanela)",
    "border: 2px solid var(--ink-line)",
    # Cantos redondos: o raio do CSS precisa ser o mesmo que o AutoHotkey
    # recorta na janela (conferido abaixo contra o configuracao.json).
    "--radius-win:",
    "border-radius: var(--radius-win)",
    # Piso do log: o operador acompanha o macro por ele.
    "min-height: 35vh",
]
# `etapa` continua no contrato, mas a tela não a mostra (decisão 1.10).
# Progresso foi removido do contrato da V3 em 2026-10-06.


def extrair_script(html: str) -> str:
    blocos = re.findall(r"<script[^>]*>(.*?)</script>", html, re.S)
    if not blocos:
        raise SystemExit("Nenhum bloco <script> encontrado.")
    return "\n".join(blocos)


def main() -> int:
    if not ALVO.exists():
        print(f"ERRO: {ALVO} nao existe.")
        return 1

    html = ALVO.read_text(encoding="utf-8")
    erros = 0

    for nome in PROIBIDOS:
        for i, linha in enumerate(html.splitlines(), start=1):
            if nome in linha:
                print(f"ERRO: nome antigo do contrato em {ALVO}:{i}: {nome}")
                print(f"      {linha.strip()}")
                erros += 1

    for nome in OBRIGATORIOS:
        if nome not in html:
            print(f"ERRO: nome do contrato da V3 ausente em {ALVO}: {nome}")
            erros += 1

    for nome in OBRIGATORIOS_GUARDA + OBRIGATORIOS_TRATADORES + OBRIGATORIOS_TELA:
        if f"function {nome}(" not in html:
            print(f"ERRO: funcao exigida ausente em {ALVO}: {nome}()")
            erros += 1

    # O raio do CSS e o recorte do AutoHotkey precisam ser o mesmo numero; sem
    # isto, mudar um lado deixa a borda do #app reta por dentro de uma janela
    # redonda (ou o contrario) sem nenhum sintoma em headless.
    if not CONFIG.exists():
        print(f"ERRO: {CONFIG} nao existe; o raio dos cantos nao pode ser conferido.")
        erros += 1
    else:
        raio = json.loads(CONFIG.read_text(encoding="utf-8"))["janela"]["raio_cantos"]
        if f"--radius-win: {raio}px" not in html:
            print(f"ERRO: {ALVO} nao declara --radius-win: {raio}px "
                  f"(janela.raio_cantos do {CONFIG})")
            erros += 1

    # Arraste: o clique nasce dentro da WebView2, que fica com a captura do
    # mouse. Sem soltar a captura antes do WM_NCLBUTTONDOWN, o move loop do
    # Windows comeca e nao recebe os movimentos — a janela fica parada, sem
    # erro nenhum. Medido com mouse real no executavel do pacote.
    if not JANELA.exists():
        print(f"ERRO: {JANELA} nao existe; o arraste nao pode ser conferido.")
        erros += 1
    else:
        fonte = JANELA.read_text(encoding="utf-8")
        corpo = re.search(r"ArrastarPonteUI\(\)\s*\{(.*?)\n\}", fonte, re.S)
        if corpo is None:
            print(f"ERRO: {JANELA} nao define ArrastarPonteUI().")
            erros += 1
        else:
            trecho = corpo.group(1)
            libera = trecho.find("ReleaseCapture")
            move = trecho.find("PostMessage(0x00A1")
            if libera < 0 or move < 0 or libera > move:
                print(f"ERRO: ArrastarPonteUI em {JANELA} precisa liberar a captura "
                      "antes do WM_NCLBUTTONDOWN, senao o arraste nao move a janela.")
                erros += 1

    # Hover dos botoes de janela: tinge o icone, nao a area do botao. Foi pedido
    # assim pelo usuario; pintar o fundo e a forma obvia de escrever hover e ja
    # esteve no arquivo uma vez, entao fica guardado.
    for seletor in (".win-btn:hover", ".win-btn-close:hover"):
        bloco = re.search(re.escape(seletor) + r"\s*\{([^}]*)\}", html)
        if bloco is None:
            print(f"ERRO: {ALVO} nao declara {seletor} com um bloco proprio.")
            erros += 1
        elif "background" in bloco.group(1):
            print(f"ERRO: {seletor} em {ALVO} pinta o fundo; o hover deve tingir so o icone.")
            erros += 1

    # Sem tooltip nos botoes de janela: o retorno do hover e o icone tingido, e
    # o `title` nativo abria um balao sobre o cabecalho. `aria-label` continua,
    # porque e nome acessivel, nao dica visual.
    for botao in ('id="btn-minimize"', 'id="btn-close"'):
        elemento = re.search(r"<button[^>]*" + re.escape(botao) + r"[^>]*>", html)
        if elemento is None:
            print(f"ERRO: {ALVO} nao tem o botao {botao}.")
            erros += 1
        elif "title=" in elemento.group(0):
            print(f"ERRO: o botao {botao} em {ALVO} declara title; o tooltip "
                  "nativo foi removido a pedido.")
            erros += 1

    # Toda variavel usada no CSS tem de estar definida em :root. O gate e
    # textual: prova que o nome existe, nao que o valor calcula. Uma variavel
    # sem definicao cai no valor inicial da propriedade sem aviso, que e o mesmo
    # modo de falha silenciosa das chaves de manifesto.
    usadas = set(re.findall(r"var\(\s*(--[a-z0-9-]+)", html))
    raiz = re.search(r":root\s*\{(.*?)\n\}", html, re.S)
    definidas = set(re.findall(r"(--[a-z0-9-]+)\s*:", raiz.group(1))) if raiz else set()
    faltando = sorted(usadas - definidas)
    if faltando:
        print("ERRO: variavel CSS usada e nao definida em :root: " + ", ".join(faltando))
        erros += 1
    else:
        print("OK: variaveis CSS definidas em :root.")

    node = shutil.which("node")
    if node is None:
        print("AVISO: node ausente; sintaxe do JS nao foi conferida.")
    else:
        with tempfile.NamedTemporaryFile("w", suffix=".js", delete=False, encoding="utf-8") as tmp:
            tmp.write(extrair_script(html))
            caminho = tmp.name
        resultado = subprocess.run([node, "--check", caminho], capture_output=True, text=True)
        pathlib.Path(caminho).unlink(missing_ok=True)
        if resultado.returncode != 0:
            print("ERRO: node --check reprovou o JavaScript da interface.")
            print(resultado.stdout + resultado.stderr)
            erros += 1
        else:
            print("OK: node --check.")

    # O harness e quem fecha a lacuna dos itens 1 a 4: ele carrega o
    # `index.html` de producao e afirma sobre o que a tela fez, nao sobre o nome
    # das guardas. As assercoes dele sao impressas porque um "OK" de gate sem
    # elas esconderia justamente o que o gate passou a provar.
    comportamento_nao_provado = False
    if not HARNESS.exists():
        print(f"ERRO: {HARNESS} nao existe; o comportamento da interface nao pode ser provado.")
        erros += 1
    else:
        comportamento = subprocess.run(
            [sys.executable, str(HARNESS)], capture_output=True, text=True
        )
        saida = (comportamento.stdout + comportamento.stderr).rstrip()
        for linha in saida.splitlines():
            # O veredito do runner é o mesmo deste gate e sai duplicado sem isto.
            # O placar ("N/M assercoes OK.") fica: é ele que diz o quanto passou.
            if linha not in ("OK", "FALHOU"):
                print(linha)
        # 0 = provado e passou; 1 = reprovado; 2 = nao ha navegador para provar.
        # Sem o desvio do 2, o "OK" do fim do gate pareceria prova de
        # comportamento numa rodada em que nada foi provado.
        if comportamento.returncode == 2:
            print("AVISO: o gate NAO provou comportamento nesta rodada.")
            comportamento_nao_provado = True
        elif comportamento.returncode != 0:
            erros += 1

    if erros:
        print("FALHOU")
        return 1
    if comportamento_nao_provado:
        print("NAO PROVADO")
        return 2
    print("OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())