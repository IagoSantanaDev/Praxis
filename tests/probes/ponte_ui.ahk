#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ajudantes.ahk
#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\utilitarios.ahk
; Probe permanente do protocolo da ponte. Prova o despacho e a conversao,
; sem WebView2: entra o envelope, saem respostas e transicoes de estado.
; O manifesto e sintetico: este probe cobre despacho, nao partida/catalogo real.

#Include *i ..\..\build\generated\Praxis_Version.ahk
#Include ..\..\vendor\WebView2.ahk
#Include ..\..\vendor\JSON.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\resultados.ahk
#Include ..\..\lib\base\execucao\parada.ahk

#Include ..\..\lib\infra\validacao_catalogo.ahk
#Include ..\..\lib\infra\catalogo.ahk
#Include ..\..\lib\infra\integridade.ahk
#Include ..\..\lib\infra\janela_ui.ahk
#Include ..\..\lib\infra\encerramento.ahk
#Include ..\..\lib\infra\erros.ahk
#Include ..\..\lib\infra\execucao_macro.ahk
#Include ..\..\lib\infra\mensagens_ui.ahk
#Include ..\..\lib\infra\contrato_ui.ahk
#Include ..\..\lib\infra\aplicacao_ui.ahk
#Include ..\..\lib\infra\recepcao_ui.ahk
#Include ..\..\lib\infra\ponte_ui.ahk
#Include ..\..\lib\infra\partida.ahk

; A partida monta o catalogo com os manifestos. Esta probe mede a ponte,
; nao os manifestos, entao as entradas nao relacionadas a partida real entram
; como duble. Os manifestos reais sao medidos nas probes proprias.
ManifestoMacroRemessaProtocolo() {
    return Map("id", "remessa_protocolo", "nome", "Remessa por protocolo"
        , "categoria", "Movimentação", "descricao", "duble"
        , "entrada", ExecutarMacroRemessaProtocoloProbe
        , "parametros", [])
}

ManifestoMacroUnirRemessas() {
    return Map("id", "unir_remessas", "nome", "Unir remessas"
        , "categoria", "Faturamento", "descricao", "duble"
        , "entrada", ExecutarMacroRemessaProtocoloProbe
        , "parametros", [])
}

ManifestoMacroFecharEGerarXml() {
    return Map("id", "fechar_e_xml", "nome", "Fechar & Gerar XML"
        , "categoria", "Faturamento", "descricao", "duble"
        , "entrada", ExecutarMacroRemessaProtocoloProbe
        , "parametros", [])
}

ManifestoMacroImprimirRelatorioRemessa() {
    return Map("id", "imprimir_relatorio_remessa", "nome", "Imprimir Relatório da Remessa"
        , "categoria", "Faturamento", "descricao", "duble"
        , "entrada", ExecutarMacroRemessaProtocoloProbe
        , "parametros", [])
}

ExecutarMacroRemessaProtocoloProbe(parametros) {
    return Map("categoria", "", "resumo", "")
}

probe_itens := []
falhas := []
notificacoes_estado := []
probe_falhar_inicio := false
probe_entrada_iniciada := false
probe_entrada_parada_iniciada := false
probe_pasta_trabalho := A_Temp "\PraxisV3-ponte-ui-" DllCall("GetCurrentProcessId")
probe_marcador := A_Temp "\Praxis\ponte_ui-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

ManifestoMacroBaixaDocumentos() {
    return Map()
}

ManifestoMacroProtocolacaoDocumentos() {
    return Map()
}

class ProbeCore {
    __New() {
        this.mensagens := []
    }

    PostWebMessageAsString(mensagem) {
        this.mensagens.Push(mensagem)
    }
}

class ProbeNavigationArgs {
    __New(uri) {
        this.Uri := uri
        this.Cancel := false
    }
}

Conferir(condicao, mensagem) {
    global falhas
    if !condicao
        falhas.Push(mensagem)
}

Conferir(ponte_ui.Count = 6
    && ponte_ui.Has("host")
    && ponte_ui.Has("controller")
    && ponte_ui.Has("core")
    && ponte_ui.Has("catalogo")
    && ponte_ui.Has("pronta")
    && ponte_ui.Has("fim_pendente"),
    "Map ponte_ui mudou de chaves")

argsNavegacao := ProbeNavigationArgs("https://example.test/?next=data:text/html")
BloquearNavegacaoPonteUI("", argsNavegacao)
Conferir(argsNavegacao.Cancel, "data:text/html fora do prefixo deveria ser bloqueado")
argsNavegacao := ProbeNavigationArgs("data:text/html,probe")
BloquearNavegacaoPonteUI("", argsNavegacao)
Conferir(!argsNavegacao.Cancel, "data:text/html no prefixo deveria ser permitido")

TipoDe(respostas) {
    tipos := []
    for resposta in respostas
        tipos.Push(resposta["tipo"])
    return tipos
}

PrimeiroDe(respostas) {
    return respostas.Length ? respostas[1] : Map()
}

DecidirMensagemProbe(dados) {
    global ponte_ui
    return ProcessarMensagemUI(dados, EstadoAtual(), ponte_ui["catalogo"])
}

AplicarMensagemProbe(dados) {
    return AplicarAcaoMensagemUI(DecidirMensagemProbe(dados))
}

NotificarEstadoProbe(estado) {
    global notificacoes_estado, probe_falhar_inicio
    RegistrarEstadoProbe(estado, notificacoes_estado)
    if (probe_falhar_inicio && estado = Configuracao.EstadoRodando)
        throw Error("Falha proposital ao notificar inicio", "ProbeNotificarEstado", "falha_inicio")
}

; ─── Recusas de protocolo ──────────────────────────────────────────────────

Conferir(PrimeiroDe(DecidirMensagemProbe(Map())["respostas"])["tipo"] = "registro",
    "envelope sem tipo deveria gerar registro de erro")

Conferir(PrimeiroDe(DecidirMensagemProbe("texto")["respostas"])["tipo"] = "registro",
    "envelope que nao e Map deveria gerar registro de erro")

Conferir(PrimeiroDe(DecidirMensagemProbe(Map("tipo", "inventado"))["respostas"])["tipo"] = "registro",
    "tipo desconhecido deveria gerar registro de erro")

; ─── Recusa de executar_macro sem macro executando ─────────────────────────

respostas := AplicarMensagemProbe(Map("tipo", "executar_macro", "macro_id", "inexistente"))
Conferir(respostas.Length = 2, "recusa de macro desconhecido deveria ter fim e estado")
Conferir(respostas[1]["categoria"] = "erro", "recusa deveria mandar fim com categoria erro")
Conferir(respostas[2]["estado"] = "ociosa", "recusa deveria mandar estado ociosa")
Conferir(EstadoAtual() = "ociosa", "recusa nao deveria alterar o estado do dono")

respostas := AplicarMensagemProbe(Map("tipo", "executar_macro"))
Conferir(respostas[1]["categoria"] = "erro",
    "pedido sem macro_id deveria ser recusado com fim erro")

; ─── parar_macro sem transicao e no-op ────────────────────────────────────

antes := EstadoAtual()
respostas := AplicarMensagemProbe(Map("tipo", "parar_macro"))
Conferir(respostas.Length = 1, "parar_macro sem transicao so deveria reenviar estado")
Conferir(respostas[1]["tipo"] = "estado", "parar_macro sem transicao nao deveria mandar fim")
Conferir(EstadoAtual() = antes, "parar_macro sem transicao nao deveria mudar o estado")

; ─── Caminho completo, com manifesto sintetico ─────────────────────────────

global entrada_ok := ProbeEntradaOk
global entrada_erro := ProbeEntradaErro
global entrada_erro_detalhado := ProbeEntradaErroDetalhado
global entrada_parada := ProbeEntradaParada

catalogo := MontarCatalogo([
    Map(
        "id", "probe_ok", "nome", "Probe OK", "categoria", "Probe",
        "descricao", "Macro sintetico que termina bem",
        "parametros", [], "entrada", entrada_ok
    ),
    Map(
        "id", "probe_erro", "nome", "Probe Erro", "categoria", "Probe",
        "descricao", "Macro sintetico que lanca ErroFatal",
        "parametros", [], "entrada", entrada_erro
    ),
    Map(
        "id", "probe_erro_detalhado", "nome", "Probe Erro Detalhado", "categoria", "Probe",
        "descricao", "Macro sintetico que lanca Error com What e Extra",
        "parametros", [], "entrada", entrada_erro_detalhado
    ),
    Map(
        "id", "probe_parada", "nome", "Probe Parada", "categoria", "Probe",
        "descricao", "Macro sintetico que lanca ParadaSolicitada",
        "parametros", [], "entrada", entrada_parada
    )
])

ponte_ui["catalogo"] := catalogo

DefinirNotificadorEstado(NotificarEstadoProbe)
IniciarExecucao("probe_anterior")
AdicionarItem(Configuracao.NivelItemInformativo, "antigo", "nao deve ir a recusa")
EncerrarExecucao(Configuracao.EstadoOciosa)
respostas := AplicarMensagemProbe(Map("tipo", "executar_macro", "macro_id", "inexistente"))
Conferir(respostas[1]["itens"].Length = 0,
    "recusa deveria formar fim sem itens da execucao anterior")

notificacoes_estado := []
resultadoDecisao := DecidirMensagemProbe(Map(
    "tipo", "executar_macro",
    "macro_id", "probe_ok",
    "parametros", Map("extra", "invalido")
))
Conferir(resultadoDecisao["respostas"][1]["categoria"] = "erro", "parametro extra deveria ser recusado")
Conferir(EstadoAtual() = "ociosa", "parametro invalido deveria ser recusado antes de iniciar")
Conferir(!registro_execucao["iniciado"], "parametro invalido nao deveria iniciar o registro")

; A decisao pura devolve acao sem alterar estado, log ou atalho.
resultadoDecisao := DecidirMensagemProbe(Map("tipo", "executar_macro", "macro_id", "probe_ok"))
Conferir(resultadoDecisao.Has("acao") && resultadoDecisao["acao"]["tipo"] = "executar",
    "execucao aceita deveria devolver acao executar")
Conferir(EstadoAtual() = "ociosa", "decisao pura nao deveria iniciar estado")
Conferir(!registro_execucao["iniciado"], "decisao pura nao deveria iniciar registro")
Conferir(notificacoes_estado.Length = 0, "decisao pura nao deveria notificar estado")

; Aplicar a acao inicia estado, registro e timer; macro executa no timer.
notificacoes_estado := []
probe_entrada_iniciada := false
Conferir(AplicarAcaoMensagemUI(resultadoDecisao).Length = 0,
    "execucao aceita nao deveria formar respostas extras")
limiteMacro := A_TickCount + 5000
while EstadoAtual() = Configuracao.EstadoRodando && A_TickCount < limiteMacro
    Sleep(10)
Conferir(probe_entrada_iniciada, "timer deveria invocar a entrada do macro")
Conferir(EstadoAtual() = Configuracao.EstadoOciosa, "macro deveria terminar e voltar a ociosa")
Conferir(MacroAtual() = "", "finalizacao deveria limpar o id do macro")
Conferir(notificacoes_estado.Length = 2
    && notificacoes_estado[1] = "rodando"
    && notificacoes_estado[2] = "ociosa",
    "execucao agendada deveria notificar inicio e finalizacao uma vez")
; A escrita do log e conferida pelo nucleo, com raiz temporaria explicita:
; Configuracao.PastaLogs e propriedade estatica read-only (medido), e o probe
; nao sobrescreve destino de producao. O fluxo acima gravou em
; Documentos\Praxis\Logs\probe_ok\probe_ok_<timestamp>.txt, apagado no relato.
IniciarExecucao("probe_ok")
IniciarRegistroNaPasta(probe_pasta_trabalho "\logs")
ProbeEntradaOk(Map())
FinalizarMacro(Map("categoria", Configuracao.CategoriaOk, "resumo", "terminou bem"), catalogo["probe_ok"])
Conferir(InStr(FileRead(CaminhoLogAtual(), "UTF-8"), "Probe | item do probe") > 0,
    "entrada sintetica deveria gravar item no log timestampado do macro")
EncerrarExecucao(Configuracao.EstadoOciosa)

; O estado ativo recusa pedido duplicado sem criar outra acao.
IniciarExecucao("probe_duplicado")
resultadoDecisao := ProcessarMensagemUI(
    Map("tipo", "executar_macro", "macro_id", "probe_ok"),
    EstadoAtual(),
    ponte_ui["catalogo"]
)
respostas := AplicarAcaoMensagemUI(resultadoDecisao)
Conferir(respostas.Length = 2, "pedido duplicado deveria responder registro e estado")
Conferir(respostas[1]["tipo"] = "registro", "pedido duplicado deveria mandar registro")
Conferir(respostas[1]["mensagem"] = "Ja existe uma execucao em andamento",
    "pedido duplicado mudou a mensagem de conflito")
Conferir(respostas[2]["estado"] = "rodando", "pedido duplicado deveria mandar o estado real")
Conferir(!resultadoDecisao.Has("acao"), "pedido duplicado nao deveria devolver acao")
Conferir(MacroAtual() = "probe_duplicado", "pedido duplicado nao deveria alterar a execucao vigente")
EncerrarExecucao(Configuracao.EstadoParado)

; A decisao de parar nao muta; aplicar muda uma vez e usa a notificacao do dono.
IniciarExecucao("probe_parar")
resultadoDecisao := ProcessarMensagemUI(
    Map("tipo", "parar_macro"),
    EstadoAtual(),
    ponte_ui["catalogo"]
)
Conferir(resultadoDecisao["acao"]["tipo"] = "parar",
    "parada durante execucao deveria devolver acao parar")
Conferir(EstadoAtual() = "rodando", "decisao de parar nao deveria mudar estado")
notificacoes_estado := []
Conferir(AplicarAcaoMensagemUI(resultadoDecisao).Length = 0,
    "transicao de parar nao deveria duplicar envelope de estado")
Conferir(EstadoAtual() = Configuracao.EstadoParando, "aplicar parar deveria levar o estado a parando")
Conferir(notificacoes_estado.Length = 1 && notificacoes_estado[1] = "parando",
    "transicao de parar deveria notificar uma vez")
EncerrarExecucao(Configuracao.EstadoParado)

; A decisao pode ficar obsoleta antes da aplicacao; o dono impede o segundo inicio.
resultadoDecisao := ProcessarMensagemUI(
    Map("tipo", "executar_macro", "macro_id", "probe_ok"),
    Configuracao.EstadoOciosa,
    ponte_ui["catalogo"]
)
IniciarExecucao("probe_corrida")
respostas := AplicarAcaoMensagemUI(resultadoDecisao)
Conferir(respostas.Length = 2 && respostas[1]["tipo"] = "registro"
    && respostas[2]["estado"] = "rodando",
    "acao obsoleta deveria responder conflito e estado atual")
Conferir(respostas[1]["mensagem"] = "Ja existe uma execucao em andamento",
    "acao obsoleta mudou a mensagem de conflito")
EncerrarExecucao(Configuracao.EstadoOciosa)

; Falha depois da transicao inicial deve limpar estado/atalho e devolver erro.
notificacoes_estado := []
registro_execucao["iniciado"] := false
registro_execucao["caminho"] := ""
registro_execucao["indisponivel"] := false
probe_falhar_inicio := true
resultadoDecisao := DecidirMensagemProbe(Map("tipo", "executar_macro", "macro_id", "probe_ok"))
respostas := AplicarAcaoMensagemUI(resultadoDecisao)
probe_falhar_inicio := false
Conferir(respostas.Length = 2 && respostas[1]["tipo"] = "fim"
    && respostas[1]["categoria"] = "erro",
    "falha apos iniciar estado deveria devolver fim erro")
Conferir(respostas[2]["tipo"] = "estado" && respostas[2]["estado"] = "ociosa",
    "rollback deveria devolver estado ociosa")
Conferir(EstadoAtual() = "ociosa" && MacroAtual() = "",
    "rollback deveria limpar execucao ativa")
Conferir(!registro_execucao["iniciado"], "falha de notificacao nao deveria iniciar registro")
Conferir(notificacoes_estado.Length = 2
    && notificacoes_estado[1] = "rodando"
    && notificacoes_estado[2] = "ociosa",
    "rollback deveria tentar notificar inicio e estado restaurado")
resumoRollback := respostas[1]["resumo"]
Conferir(InStr(resumoRollback, "Origem: ProbeNotificarEstado")
    && InStr(resumoRollback, "Simbolo: falha_inicio")
    && InStr(resumoRollback, "Arquivo: ")
    && InStr(resumoRollback, "linha "),
    "resumo de rollback deveria preservar What, Extra, arquivo e linha")
DefinirNotificadorEstado("")

; ─── Frente da janela e atalho de parada ──────────────────────────────────

AtivarAtalhoParada(AtalhoPararMacro)
IniciarExecucao("probe_f3")
AtalhoPararMacro()
Conferir(EstadoAtual() = "parando", "o handler de F3 deveria encaminhar parar_macro para o estado parando")
DesativarAtalhoParada(AtalhoPararMacro)
EncerrarExecucao("parado")

host_anterior := ponte_ui["host"]
probe_janela := Gui("+AlwaysOnTop", "Praxis Probe Frente")
probe_janela.Show("w320 h160")
ponte_ui["host"] := probe_janela
WinMinimize("ahk_id " probe_janela.Hwnd)
TrazerPonteUIParaFrente()
Conferir(WinActive("ahk_id " probe_janela.Hwnd), "janela deveria voltar para a frente ao fim do macro")
probe_janela.Destroy()
ponte_ui["host"] := host_anterior

; ─── Mensagens da janela ──────────────────────────────────────────────────

; As tres sao comandos de janela: acao sem resposta. O efeito de arrastar
; (move loop esperando o botao do mouse) e o de fechar (ExitApp, que mataria o
; probe antes do relato) ficam para a rodada no MV; aqui se prova o despacho,
; e a minimizacao e executada numa janela real de prova.
for comando in [["arrastar_janela", "arrastar"], ["minimizar_janela", "minimizar"], ["fechar_janela", "fechar"]] {
    resultadoDecisao := ProcessarMensagemUI(Map("tipo", comando[1]), EstadoAtual(), ponte_ui["catalogo"])
    Conferir(resultadoDecisao["respostas"].Length = 0
        && resultadoDecisao["acao"]["tipo"] = comando[2],
        comando[1] " deveria devolver acao " comando[2] " sem resposta")
}

host_antes_minimizar := ponte_ui["host"]
probe_min := Gui("+ToolWindow", "Praxis Probe Minimizar")
probe_min.Show("w320 h160")
ponte_ui["host"] := probe_min
MinimizarPonteUI()
Conferir(WinGetMinMax("ahk_id " probe_min.Hwnd) = -1,
    "MinimizarPonteUI deveria minimizar a janela")
probe_min.Restore()
probe_min.Destroy()
ponte_ui["host"] := host_antes_minimizar

; ─── Tamanho fixo da janela ────────────────────────────────────────────────

; A janela nao pode maximizar, redimensionar nem encolher: os estilos do
; Windows nao tem WS_THICKFRAME nem WS_MAXIMIZEBOX (medido em 2.0.30:
; Gui("-Caption") = 0x940A0000), e SC_MAXIMIZE — o mesmo comando de Win+Up e
; do menu de sistema — nao muda estado nem tamanho.
host_antes_fixa := ponte_ui["host"]
probe_fixa := Gui("-Caption", "Praxis Probe Tamanho Fixo")
probe_fixa.Show("w320 h160")
ponte_ui["host"] := probe_fixa
FixarTamanhoPonteUI()

estilo := WinGetStyle("ahk_id " probe_fixa.Hwnd)
Conferir(!(estilo & 0x00040000), "janela fixa nao deveria ter WS_THICKFRAME")
Conferir(!(estilo & 0x00010000), "janela fixa nao deveria ter WS_MAXIMIZEBOX")

WinGetPos(&antes_x, &antes_y, &antes_l, &antes_a, "ahk_id " probe_fixa.Hwnd)
PostMessage(0x0112, 0xF030, 0, , "ahk_id " probe_fixa.Hwnd) ; SC_MAXIMIZE
Sleep(50)
WinGetPos(&depois_x, &depois_y, &depois_l, &depois_a, "ahk_id " probe_fixa.Hwnd)
Conferir(WinGetMinMax("ahk_id " probe_fixa.Hwnd) = 0,
    "SC_MAXIMIZE nao deveria maximizar a janela fixa")
Conferir(antes_l = depois_l && antes_a = depois_a,
    "SC_MAXIMIZE nao deveria alterar o tamanho da janela fixa")

; Cantos redondos: o retorno e a prova de que a regiao foi aplicada. O
; GetWindowRgn ficou de fora porque o valor dele depende do DWM e ja confundiu
; uma medicao; a janela real e conferida na rodada do executavel.
Conferir(ArredondarCantosPonteUI(),
    "ArredondarCantosPonteUI deveria aplicar um recorte de cantos")

probe_fixa.Destroy()
ponte_ui["host"] := host_antes_fixa

; ─── Conversao das excecoes ────────────────────────────────────────────────

; IniciarExecucao so aceita ociosa/parado/erro e recusa rodando/parando com
; falso — sem mudar o estado. Por isso cada rodada precisa partir de um
; estado terminal, e nao de um que a rodada anterior deixou aberto.
; Chama o conversor direto: no app ele chega por SetTimer, mas a funcao e
; comum e o que se prova aqui e a conversao, nao o agendamento.
ponte_ui["core"] := ProbeCore()
ponte_ui["pronta"] := true
IniciarExecucao("probe_erro")
IniciarRegistro()
ExecutarMacroAgendado(
    entrada_erro,
    Map(),
    ponte_ui["catalogo"][MacroAtual()],
    AtalhoPararMacro,
    NotificarConclusaoMacroUI
)
Conferir(EstadoAtual() = "erro", "ErroFatal deveria virar estado erro")

IniciarExecucao("probe_erro_detalhado")
IniciarRegistroNaPasta(probe_pasta_trabalho "\logs")
coreProbe := ProbeCore()
ponte_ui["core"] := coreProbe
ExecutarMacroAgendado(
    entrada_erro_detalhado,
    Map(),
    ponte_ui["catalogo"][MacroAtual()],
    AtalhoPararMacro,
    NotificarConclusaoMacroUI
)
ponte_ui["core"] := ""
ponte_ui["pronta"] := false
Conferir(EstadoAtual() = "erro", "Error com What e Extra deveria virar estado erro")
mensagemErroDetalhado := coreProbe.mensagens.Length ? coreProbe.mensagens[1] : ""
Conferir(InStr(mensagemErroDetalhado, "Origem: ProbeEntradaErroDetalhado")
    && InStr(mensagemErroDetalhado, "Simbolo: simboloProbe")
    && InStr(mensagemErroDetalhado, "Arquivo: ")
    && InStr(mensagemErroDetalhado, "linha "),
    "resumo enviado a UI deveria preservar What, Extra, arquivo e linha")
logErroDetalhado := ""
try logErroDetalhado := FileRead(CaminhoLogAtual(), "UTF-8")
Conferir(InStr(logErroDetalhado, "Origem: ProbeEntradaErroDetalhado")
    && InStr(logErroDetalhado, "Simbolo: simboloProbe")
    && InStr(logErroDetalhado, "Arquivo: ")
    && InStr(logErroDetalhado, "linha "),
    "resumo gravado no log deveria preservar What, Extra, arquivo e linha")

; ─── Notificacao da base com core vazio (achado N4) ───
; Janela de reconstrucao da UI: o core fica vazio por ate 60 s. Os
; notificadores da partida passam, mas nao podem encerrar o Praxis — o
; arquivo de log nao depende do core, e o macro precisa sobreviver a uma
; janela que a reconstrucao fecha sozinha. Sem a guarda, EnviarParaUI
; chamaria FalharEnvioPonteUI, que mostra dialogo e sai (decisao B3),
; e este probe morreria sem marcador.
LigarBaseNaPonteUI()
ponte_ui["core"] := ""
IniciarExecucao("probe_core_vazio")
IniciarRegistroNaPasta(probe_pasta_trabalho "\logs")
notificouSemLancar := true
try {
    Registrar("aviso", "linha gravada durante a reconstrucao da UI")
    Registrar("erro", "segunda linha gravada durante a reconstrucao da UI")
    NotificarEstadoNaUI("rodando")
} catch as erroNotificacao {
    notificouSemLancar := false
}
Conferir(notificouSemLancar, "notificacao com core vazio nao deveria lancar")
logCoreVazio := ""
try logCoreVazio := FileRead(CaminhoLogAtual(), "UTF-8")
Conferir(InStr(logCoreVazio, "linha gravada durante a reconstrucao da UI")
    && InStr(logCoreVazio, "segunda linha gravada durante a reconstrucao da UI"),
    "arquivo de log deveria receber as linhas mesmo sem interface")
EncerrarExecucao("erro")

; A rodada seguinte parte do erro da anterior: IniciarExecucao aceita erro,
; e nao ha execucao aberta para EncerrarExecucao.
ponte_ui["core"] := ProbeCore()
ponte_ui["pronta"] := true
IniciarExecucao("probe_parada")
MarcarParando()
IniciarRegistroNaPasta(probe_pasta_trabalho "\logs")
probe_entrada_parada_iniciada := false
ponte_ui["core"] := ProbeCore()
ponte_ui["pronta"] := true
ExecutarMacroAgendado(
    entrada_parada,
    Map(),
    ponte_ui["catalogo"][MacroAtual()],
    AtalhoPararMacro,
    NotificarConclusaoMacroUI
)
Conferir(EstadoAtual() = "parado", "ParadaSolicitada deveria virar estado parado")
Conferir(!probe_entrada_parada_iniciada,
    "entrada do macro nao deveria iniciar quando a parada ja esta marcada")
Conferir(MacroAtual() = "", "parada antes da entrada deveria passar pela finalizacao normal")
fimParadaRecebido := false
for mensagem in ponte_ui["core"].mensagens {
    envelope := JSON.parse(mensagem)
    if (envelope.Has("tipo") && envelope["tipo"] = "fim"
        && envelope.Has("categoria") && envelope["categoria"] = "parado")
        fimParadaRecebido := true
}
Conferir(fimParadaRecebido,
    "parada antes da entrada deveria enviar fim parado pela conclusao normal")
logParadaInicio := FileRead(CaminhoLogAtual(), "UTF-8")
Conferir(InStr(logParadaInicio, "Execucao parada a pedido") > 0,
    "parada antes da entrada deveria gravar o resumo final no log")

; ─── Relato ───────────────────────────────────────────────────────────────

; O fluxo exercita IniciarRegistro(), que grava em Documentos\Praxis\Logs\<id>
; com os ids deste probe; as pastas sao apagadas no fim. Configuracao.PastaLogs
; e propriedade estatica read-only, e os ids probe_* sao exclusivos deste teste.
for probe_id in ["probe_ok", "probe_erro", "probe_parada"] {
    pastaProbe := Configuracao.PastaLogs "\" probe_id
    if DirExist(pastaProbe)
        DirDelete(pastaProbe, true)
}

if DirExist(probe_pasta_trabalho)
    DirDelete(probe_pasta_trabalho, true)
if falhas.Length {
    FileAppend("FAIL: ponte_ui`n" JoinLines(falhas) "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
FileAppend("OK: ponte_ui`n", probe_marcador, "UTF-8")
ExitApp(0)

; ─── Entradas sinteticas ──────────────────────────────────────────────────

ProbeEntradaOk(parametros) {
    global probe_entrada_iniciada
    probe_entrada_iniciada := true
    AdicionarItem(Configuracao.NivelItemInformativo, "Probe", "item do probe")
    return Map("categoria", Configuracao.CategoriaOk, "resumo", "terminou bem")
}

ProbeEntradaErro(parametros) {
    throw ErroFatal("Falha proposital do probe", "ProbeEntradaErro")
}

ProbeEntradaErroDetalhado(parametros) {
    throw Error("Falha sintetica do interpretador", "ProbeEntradaErroDetalhado", "simboloProbe")
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: ponte_ui`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

ProbeEntradaParada(parametros) {
    global probe_entrada_parada_iniciada
    probe_entrada_parada_iniciada := true
    VerificarParada()
}

JoinLines(itens) {
    texto := ""
    for i, item in itens
        texto .= (i > 1 ? "`n" : "") item
    return texto
}