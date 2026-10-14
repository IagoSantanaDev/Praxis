#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\telas\janela_impressao\constantes.ahk
#Include ..\..\lib\telas\janela_impressao\auxiliares.ahk
#Include ..\..\lib\telas\janela_impressao\partes.ahk
#Include ..\..\lib\telas\janela_impressao\fluxo.ahk

probe_marcador := A_Temp "\Praxis\impressao_fluxo-" A_ScriptHwnd ".txt"
probe_raiz_log := A_Temp "\Praxis\impressao-fluxo-log-" A_ScriptHwnd
probe_titulo_relatorio := "ProbeRelatorioImpressao-" A_ScriptHwnd
probe_relatorio_gui := ""
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    SetTimer(CriarJanelaRelatorioProbe, -300)
    inicioEspera := A_TickCount
    janela := GarantirJanelaRelatorio(probe_titulo_relatorio, "Relatório de prova")
    duracaoEspera := A_TickCount - inicioEspera
    if (duracaoEspera < 200 || !WinExist(janela))
        throw Error("GarantirJanelaRelatorio nao esperou a tela sintetica aparecer")
    probe_relatorio_gui.Destroy()
    probe_relatorio_gui := ""

    if !ConfirmarAcionamentoImpressao(false, true, "Relatório de prova")
        throw Error("Andamento presente deveria confirmar impressao apesar de falha no clique")
    if ConfirmarAcionamentoImpressao(true, false, "Relatório de prova")
        throw Error("Clique sem andamento nao deveria confirmar impressao")
    falhaAcionamentoCapturada := false
    try ConfirmarAcionamentoImpressao(false, false, "Relatório de prova")
    catch ErroFatal as erro {
        falhaAcionamentoCapturada := true
        if (erro.What != "AcionarImpressao")
            throw Error("Falha sem clique e sem andamento nao nomeou AcionarImpressao")
    }
    if !falhaAcionamentoCapturada
        throw Error("Falha sem clique e sem andamento deveria ser fatal")

    if WinExist(IMPRESSAO_JANELA_FUNDO)
        throw Error("Ha instancia de fundo do RWRBE60.EXE nesta maquina; o caso so vale sem ela")
    if !DescartarRelatoriosDeFundo()
        throw Error("DescartarRelatoriosDeFundo deveria aceitar nao existir instancia de fundo")

    if !IniciarExecucao("impressao_fluxo_probe")
        throw Error("Nao iniciou execucao para testar o aviso")
    IniciarRegistroNaPasta(probe_raiz_log)

    AvisarAndamentoAusente(Configuracao.TimeoutTela)
    itens := ItensAcumulados()
    if (itens.Length != 1
        || itens[1]["nivel"] != Configuracao.NivelItemAviso
        || itens[1]["rotulo"] != IMPRESSAO_ROTULO_ITEM)
        throw Error("Andamento ausente deveria gerar um unico item de aviso com o rotulo da tela")
    if (itens[1]["mensagem"] != StrReplace(Configuracao.TextoImpressaoAndamentoNaoApareceu
        , "{timeout}", Configuracao.TimeoutTela / 1000))
        throw Error("Aviso de andamento ausente nao substituiu o prazo configurado")
    if InStr(itens[1]["mensagem"], "{timeout}")
        throw Error("Aviso de andamento ausente ficou com o marcador do prazo")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    FileAppend("OK: impressao_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: impressao_fluxo")
ExitApp()

CriarJanelaRelatorioProbe() {
    global probe_titulo_relatorio, probe_relatorio_gui
    probe_relatorio_gui := Gui("+AlwaysOnTop", probe_titulo_relatorio)
    probe_relatorio_gui.Add("Text", , "Relatorio sintetico")
    probe_relatorio_gui.Show()
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: impressao_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}