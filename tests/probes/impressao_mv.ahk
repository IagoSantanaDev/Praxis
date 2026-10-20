#Requires AutoHotkey v2.0
#SingleInstance Force

; Rodada manual no MV do fluxo de tela da Janela de Impressao.
;
; PRE-CONDICAO: o operador abre, no FFCV e na mao, a tela "Relatorio de
; Atendimentos da Remessa" e deixa ela aberta. O fluxo nao abre a tela
; (decisao 1.24): quem abre e quem a mantem aberta e quem chama.
;
; O que este script mede, e nao o que ele julga:
;   - o que cada tela do fluxo encontrou (hwnd, PID, classe);
;   - quanto tempo cada espera levou;
;   - se o fluxo devolveu true (impressao confirmada) ou false (so aviso);
;   - os itens acumulados pelo dono do estado durante a rodada.
; O veredito do roteiro visual e do usuario: o script nao decide se a tela
; do MV ficou como deveria.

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

probe_id := "impressao_mv"
probe_marcador := A_Temp "\Praxis\" probe_id "-" A_ScriptHwnd ".txt"
probe_relatorio := A_Temp "\Praxis\" probe_id "-" A_ScriptHwnd ".relatorio.txt"
probe_raiz_log := A_Temp "\Praxis\" probe_id "-log-" A_ScriptHwnd

OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

inicio := A_TickCount
linhasRelatorio := []
hwndInicial := 0

try {
    ; ── Pre-condicao ────────────────────────────────────────────────────────
    hwndInicial := WinExist(IMPRESSAO_JANELA_RELATORIO)
    if !hwndInicial
        throw Error("A tela '" IMPRESSAO_TITULO_RELATORIO "' nao esta aberta. Abra no FFCV e rode de novo.")

    Anotar("relatorio_presente", "sim")
    Anotar("relatorio_hwnd", hwndInicial)
    Anotar("relatorio_pid", WinGetPID(hwndInicial))
    Anotar("relatorio_classe", WinGetClass(hwndInicial))
    Anotar("relatorio_ativa", WinActive(IMPRESSAO_JANELA_RELATORIO) ? "sim" : "nao")
    Anotar("fundo_presente_antes", WinExist(IMPRESSAO_JANELA_FUNDO) ? "sim" : "nao")

    ; ── Execucao ────────────────────────────────────────────────────────────
    if !IniciarExecucao(probe_id)
        throw Error("Nao iniciou a execucao para a rodada da impressao.")
    IniciarRegistroNaPasta(probe_raiz_log)
    Anotar("log_em_arquivo", probe_raiz_log "\" probe_id ".txt")

    t0 := A_TickCount
    retorno := ImprimirRelatorioAtendimentos()
    Anotar("confirmada", retorno["confirmada"] ? "true (impressao confirmada)" : "false (so evento)")
    Anotar("eventos", retorno["eventos"].Length)
    Anotar("duracao_total_ms", A_TickCount - t0)
    ; ── Estado depois ───────────────────────────────────────────────────────
    Anotar("relatorio_presente_depois", WinExist(IMPRESSAO_JANELA_RELATORIO) ? "sim" : "nao")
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
    MsgBox("OK: " probe_id "`nRelatorio: " probe_relatorio, "Praxis - " probe_id, "Iconx")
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
    global probe_relatorio, linhasRelatorio, inicio
    arquivo := FileOpen(probe_relatorio, "w", Configuracao.CodificacaoUtf8)
    try {
        arquivo.WriteLine("Rodada MV do fluxo de tela da Janela de Impressao")
        arquivo.WriteLine("Script: " A_ScriptFullPath)
        arquivo.WriteLine("Quando: " FormatTime(, "dd/MM/yyyy HH:mm:ss"))
        arquivo.WriteLine("")
        arquivo.WriteLine("Prazo de tela (s): " Configuracao.TimeoutTelaMs / 1000)
        arquivo.WriteLine("Estabilidade exigida (ms): " Configuracao.EstabilidadeTelaMs)
        arquivo.WriteLine("Fechamento do andamento: aguarda " Configuracao.AusenciaEstavelMs " ms sem janela correspondente; sem prazo total, Parar continua disponivel.")
        arquivo.WriteLine("")
        arquivo.WriteLine("Situacao inicial da tela do relatorio: " (hwndInicial ? "aberta" : "AUSENTE - pre-condicao nao cumprida"))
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
    return "valor nao Error: " erro
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador, probe_id
    DirCreate(A_Temp "\Praxis")
    detalhe := Descrever(erro)
    FileAppend("FAIL: " probe_id "`n" detalhe "`n", probe_marcador, Configuracao.CodificacaoUtf8)
    MsgBox("FAIL: " probe_id "`n" detalhe, "Praxis - " probe_id, "Iconx")
    ExitApp(1)
}