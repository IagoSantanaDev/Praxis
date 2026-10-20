#Requires AutoHotkey v2.0
#SingleInstance Force

; Rodada manual no MV do fluxo da tela de Relatório de Registro de Envio.
;
; PRE-CONDIÇÃO: o operador abre, no FFCV e na mão, a tela "Relatório de
; Registro de Envio" e deixa ela aberta. O fluxo não abre a tela (1.24):
; quem abre é quem a mantém aberta e quem chama.
;
; O que este script mede, e não o que ele julga:
;   - o que cada tela do fluxo encontrou (hwnd, PID, classe);
;   - o texto que estava em Quant. Cópias antes e depois;
;   - quanto tempo cada espera levou;
;   - se o fluxo devolveu true (impressão confirmada) ou false (só aviso);
;   - os itens acumulados pelo dono do estado durante a rodada.
; O veredito do roteiro visual é do usuário: o script não decide se a tela
; do MV ficou como deveria.

; ── EDITAR ANTES DE RODAR ────────────────────────────────────────────────────
; Texto a mandar para Quant. Cópias. Vazio ou o valor que já vem na tela
; pulam a escrita; dígitos diferentes reescrevem o campo.
RONDADA_COPIAS := "1"
; ────────────────────────────────────────────────────────────────────────────

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\diario.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\telas\janela_impressao\constantes.ahk
#Include ..\..\lib\telas\janela_impressao\auxiliares.ahk
#Include ..\..\lib\telas\janela_impressao\partes.ahk
#Include ..\..\lib\telas\janela_impressao\fluxo.ahk

probe_id := "impressao_envio_mv"
probe_marcador := A_Temp "\Praxis\" probe_id "-" A_ScriptHwnd ".txt"
probe_relatorio := A_Temp "\Praxis\" probe_id "-" A_ScriptHwnd ".relatorio.txt"
probe_raiz_log := A_Temp "\Praxis\" probe_id "-log-" A_ScriptHwnd

OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

inicio := A_TickCount
linhasRelatorio := []
hwndInicial := 0
copiasAntes := ""

try {
    ; ── Pre-condição ────────────────────────────────────────────────────────
    hwndInicial := WinExist(IMPRESSAO_JANELA_ENVIO)
    if !hwndInicial
        throw Error("A tela '" IMPRESSAO_TITULO_ENVIO "' não está aberta. Abra no FFCV e rode de novo.")

    Anotar("relatorio_presente", "sim")
    Anotar("relatorio_hwnd", hwndInicial)
    Anotar("relatorio_pid", WinGetPID(hwndInicial))
    Anotar("relatorio_classe", WinGetClass(hwndInicial))
    Anotar("relatorio_ativa", WinActive(IMPRESSAO_JANELA_ENVIO) ? "sim" : "nao")
    Anotar("fundo_presente_antes", WinExist(IMPRESSAO_JANELA_FUNDO) ? "sim" : "nao")

    copiasAntes := Trim(LerTexto("ahk_id " hwndInicial, IMPRESSAO_CAMPO_COPIAS))
    Anotar("copias_enviadas", DescreverValorRecusado(RONDADA_COPIAS))
    Anotar("copias_pular_escrita", CopiasJaPreenchidas(RONDADA_COPIAS) ? "sim" : "nao")
    Anotar("copias_antes", copiasAntes)

    ; ── Execução ────────────────────────────────────────────────────────────
    if !IniciarExecucao(probe_id)
        throw Error("Não iniciei a execução para a rodada da impressão.")
    IniciarRegistroNaPasta(probe_raiz_log)
    Anotar("log_em_arquivo", probe_raiz_log "\" probe_id ".txt")

    t0 := A_TickCount
    retorno := ImprimirRelatorioEnvio(RONDADA_COPIAS)
    Anotar("confirmada", retorno["confirmada"] ? "true (impressão confirmada)" : "false (só evento)")
    Anotar("eventos", retorno["eventos"].Length)
    Anotar("duracao_total_ms", A_TickCount - t0)

    ; ── Estado depois ───────────────────────────────────────────────────────
    Anotar("relatorio_presente_depois", WinExist(IMPRESSAO_JANELA_ENVIO) ? "sim" : "nao")
    Anotar("andamento_presente_depois", WinExist(IMPRESSAO_JANELA_ANDAMENTO) ? "sim" : "nao")
    Anotar("fundo_presente_depois", WinExist(IMPRESSAO_JANELA_FUNDO) ? "sim" : "nao")

    itens := ItensAcumulados()
    Anotar("itens_acumulados", itens.Length)
    for item in itens
        Anotar("item", item["nivel"] " | " item["rotulo"] " | " item["mensagem"])

    EncerrarExecucao(retorno ? Configuracao.EstadoOciosa : Configuracao.EstadoParado)

    Anotar("duracao_total_probe_ms", A_TickCount - inicio)
    GravarRelatorio()
    FileAppend("OK: " probe_id "`n", probe_marcador, Configuracao.CodificacaoUtf8)
    MsgBox("OK: " probe_id "`nRelatório: " probe_relatorio, "Praxis - " probe_id, "Iconx")
    ExitApp()
} catch Any as erro {
    Anotar("erro", Descrever(erro))
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao(Configuracao.EstadoErro)
    GravarRelatorio()
    RegistrarFalhaProbe(erro)
}

Anotar(chave, valor) {
    global linhasRelatorio
    linhasRelatorio.Push(chave " = " valor)
}

GravarRelatorio() {
    global probe_relatorio, linhasRelatorio, inicio, copiasAntes
    arquivo := FileOpen(probe_relatorio, "w", Configuracao.CodificacaoUtf8)
    try {
        arquivo.WriteLine("Rodada MV do fluxo de registro de envio")
        arquivo.WriteLine("Script: " A_ScriptFullPath)
        arquivo.WriteLine("Quando: " FormatTime(, "dd/MM/yyyy HH:mm:ss"))
        arquivo.WriteLine("")
        arquivo.WriteLine("Cópias enviadas: " DescreverValorRecusado(RONDADA_COPIAS))
        arquivo.WriteLine("Cópias lidas na tela antes: " copiasAntes)
        arquivo.WriteLine("")
        arquivo.WriteLine("Prazo de tela (s): " Configuracao.TimeoutTelaMs / 1000)
        arquivo.WriteLine("Estabilidade exigida (ms): " Configuracao.EstabilidadeTelaMs)
        arquivo.WriteLine("Fechamento do andamento: aguarda " Configuracao.AusenciaEstavelMs " ms sem janela correspondente; sem prazo total, Parar continua disponível.")
        arquivo.WriteLine("")
        arquivo.WriteLine("Situação inicial da tela do relatório: " (hwndInicial ? "aberta" : "AUSENTE - pre-condição não cumprida"))
        arquivo.WriteLine("")
        for linha in linhasRelatorio
            arquivo.WriteLine(linha)
    } finally {
        arquivo.Close()
    }
}

Descrever(erro) {
    if (erro is Error)
        return erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    if IsObject(erro)
        return Type(erro)
    return "valor não Error: " erro
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador, probe_id
    DirCreate(A_Temp "\Praxis")
    detalhe := Descrever(erro)
    FileAppend("FAIL: " probe_id "`n" detalhe "`n", probe_marcador, Configuracao.CodificacaoUtf8)
    MsgBox("FAIL: " probe_id "`n" detalhe, "Praxis - " probe_id, "Iconx")
    ExitApp(1)
}