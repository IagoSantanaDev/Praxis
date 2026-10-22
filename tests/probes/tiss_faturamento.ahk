#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\tiss_xml\constantes.ahk
#Include ..\..\lib\telas\tiss_xml\auxiliares.ahk
#Include ..\..\lib\telas\tiss_xml\partes.ahk

probe_marcador := A_Temp "\Praxis\tiss_faturamento-" A_ScriptHwnd ".txt"
pastaImagemProbe := A_ScriptDir "\ImageSearch"
arquivosImagemProbe := [
    pastaImagemProbe "\tela_tiss.png",
    pastaImagemProbe "\tiss_log_evento.png",
    pastaImagemProbe "\tiss_regerar_lotes.png"
]
falhou := false
OnError(GravarFalhaProbe)
DirCreate(A_Temp "\Praxis")
DirCreate(pastaImagemProbe)

try {
    if !IniciarExecucao("tiss_faturamento")
        throw Error("Nao iniciou execucao de probe")

    if (ResultadoPopupFaturamento(1) != "regerar"
        || ResultadoPopupFaturamento(0) != ""
        || ClassificarPopupFaturamento("Mensagem ao Usuário do MV 2000", 0) != "mensagem"
        || ClassificarPopupFaturamento("Mensagem ao Usuário do Mv2000", 0) != "mensagem"
        || ClassificarPopupFaturamento("Mensagem ao Usuário", 1) != "regerar"
        || ClassificarPopupFaturamento("Mensagem ao Usuário", 0) != "imagem_desconhecida"
        || ClassificarPopupFaturamento("Outro popup", 1) != "")
        throw Error("Popup TISS classificado incorretamente")

    resultadoLogEvento := ResultadoTelaFaturamento(2)
    if (ResultadoTelaFaturamento(1)["estado"] != "tela_tiss"
        || resultadoLogEvento["estado"] != "log_evento"
        || !resultadoLogEvento["erro_mv"]
        || ResultadoTelaFaturamento(3)["estado"] != "xml_gerado"
        || ResultadoTelaFaturamento(4)["estado"] != ""
        || ResultadoTelaFaturamento(4)["erro_mv"])
        throw Error("Estado após Button7 classificado incorretamente")

    if (TISS_MODAL_FATURAMENTO != "ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
        || TISS_BOTAO_VISUALIZAR_LOG != "Button2"
        || TISS_BOTAO_OK_FATURAMENTO != "Button2"
        || TISS_ROTULO_SIM_REGERAR != "&Sim")
        throw Error("Seletores de popup TISS divergem do contrato")

    fontes := [
        A_ScriptDir "\..\..\assets\tiss_xml\tela_tiss.png",
        A_ScriptDir "\..\..\assets\tiss_xml\tiss_log_evento.png",
        A_ScriptDir "\..\..\assets\tiss_xml\tiss_regerar_lotes.png"
    ]
    for indice, fonte in fontes
        FileCopy(fonte, arquivosImagemProbe[indice], 1)

    for indice, tipo in ["tela_tiss", "log_evento", "regerar_lotes"] {
        imagem := CaminhoImagemTiss(tipo)
        janelaGui := Gui("+ToolWindow", "Praxis Probe TISS " tipo)
        janelaGui.AddPicture("", imagem)
        janelaGui.Show("w420 h300")
        janela := "ahk_id " janelaGui.Hwnd
        if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
            throw Error("Nao consegui ativar a janela sintetica: " tipo)
        if (AguardarImagem(janela, [imagem], AreaCliente(janela), 0) != 1)
            throw Error("ImageSearch nao encontrou o asset: " tipo)
        if (tipo = "tela_tiss") {
            modalAntes := TISS_MODAL_FATURAMENTO
            TISS_MODAL_FATURAMENTO := "ahk_id 999999"
            try {
                if !AguardarImagemTissEstavel(janela, imagem, A_TickCount)
                    throw Error("A imagem TISS nao ficou estavel")
            } finally {
                TISS_MODAL_FATURAMENTO := modalAntes
            }
        }
        janelaGui.Destroy()
    }

    IniciarRegistroNaPasta(A_Temp "\Praxis\tiss_faturamento_logs")
    if (CaminhoLogAtual() = "")
        throw Error("Nao iniciou registro temporario")
    notificacoes := 0
    DefinirNotificadorRegistro(RegistrarNotificacaoProbe)
    popupSemTitulo := Gui("+ToolWindow", "")
    popupSemTitulo.Show()
    if (WinGetTitle("ahk_id " popupSemTitulo.Hwnd) != ""
        || EhPopupFaturamento(popupSemTitulo.Hwnd))
        throw Error("Janela sem titulo foi classificada como popup TISS")
    popupSemTitulo.Destroy()

    textoMensagem := "Mensagem somente no arquivo de log"
    popupMensagem := Gui("+ToolWindow", "Mensagem ao Usuário do MV 2000")
    popupMensagem.AddEdit("w300", textoMensagem)
    popupMensagem.AddButton(, "Cancelar")
    botaoOk := popupMensagem.AddButton(, "OK")
    botaoOk.OnEvent("Click", (*) => popupMensagem.Destroy())
    popupMensagem.Show()
    if !EhPopupFaturamento(popupMensagem.Hwnd)
        throw Error("Popup conhecido nao foi classificado como popup TISS")
    TratarPopupFaturamento(popupMensagem.Hwnd, A_TickCount)
    if InStr(FileRead(CaminhoLogAtual(), "UTF-8"), textoMensagem) = 0
        throw Error("Texto de Edit1 nao foi gravado no log")
    if (notificacoes != 0)
        throw Error("Texto do popup foi enviado a notificacao de UI")

    popupRegerar := Gui("+ToolWindow", "Mensagem ao Usuário")
    popupRegerar.AddPicture("", CaminhoImagemTiss("regerar_lotes"))
    popupRegerar.AddButton(, "Não")
    botaoSim := popupRegerar.AddButton(, "&Sim")
    botaoSim.OnEvent("Click", (*) => popupRegerar.Destroy())
    popupRegerar.Show("w420 h300")
    TratarPopupFaturamento(popupRegerar.Hwnd, A_TickCount)

    FileAppend("OK: tiss_faturamento`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    GravarFalhaProbe(erro)
} finally {
    for arquivo in arquivosImagemProbe {
        if FileExist(arquivo)
            FileDelete(arquivo)
    }
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(falhou ? 1 : 0)

MsgBox(falhou ? "FAIL: tiss_faturamento" : "OK: tiss_faturamento")
ExitApp()

GravarFalhaProbe(erro, *) {
    global probe_marcador, arquivosImagemProbe
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: tiss_faturamento`n" detalhe "`n", probe_marcador, "UTF-8")
    for arquivo in arquivosImagemProbe {
        if FileExist(arquivo)
            FileDelete(arquivo)
    }
    ExitApp(1)
}

RegistrarNotificacaoProbe(nivel, texto) {
    global notificacoes
    notificacoes += 1
}
