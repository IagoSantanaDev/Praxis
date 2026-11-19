#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova o estado do botão Abrir Remessa e a sequência dos modais sem iniciar o MV.
#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\popups.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\captura.ahk
#Include ..\..\lib\telas\ffcv_remessa\constantes.ahk
#Include ..\..\lib\telas\ffcv_remessa\auxiliares.ahk
#Include ..\..\lib\telas\ffcv_remessa\partes.ahk
#Include ..\..\lib\telas\janela_impressao\constantes.ahk
#Include ..\..\lib\telas\janela_impressao\auxiliares.ahk
#Include ..\..\lib\telas\janela_impressao\partes.ahk
#Include ..\..\lib\telas\janela_impressao\fluxo.ahk
#Include ..\..\lib\telas\ffcv_remessa\fluxo.ahk

probe_marcador := A_Temp "\Praxis\ffcv_remessa_abertura-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

MV_MODAL_FORMS := "Forms"
MV_MODAL_FECHAMENTO := "Sistema de Faturamento de Contas de Convênio"
MV_MODAL_MENSAGEM := "Praxis Probe Modal Desconhecido"
sequenciaAberturaProbe := []
formulariosConfirmadosProbe := 0
atrasoFechamentoFormsProbe := 0
cliquesAbrirProbe := 0
falhou := false

try {
    if !IniciarExecucao("ffcv_remessa_abertura")
        throw Error("Nao iniciou execucao de probe")
    if (FFCV_REMESSA_BOTAO_ABRIR != "Button4"
        || FFCV_REMESSA_BOTAO_ABRIR_TEXTO != "&4 - Abrir Remessa")
        throw Error("Contrato do botão/modal de abertura divergiu")
    fluxo := FileRead(A_ScriptDir "\..\..\lib\telas\ffcv_remessa\fluxo.ahk", "UTF-8")
    inicioFluxoAbrir := InStr(fluxo, "AbrirRemessaExistente(convenio, competencia, remessa) {")
    fimFluxoAbrir := InStr(fluxo, "`nInserirContasNaRemessa(", false, inicioFluxoAbrir)
    corpoFluxoAbrir := SubStr(fluxo, inicioFluxoAbrir, fimFluxoAbrir - inicioFluxoAbrir)
    if !RegExMatch(corpoFluxoAbrir, "m)^\s*return estado\s*$")
        throw Error("AbrirRemessaExistente nao devolve o estado retornado pela tela.")

    ; Desabilitado significa ja aberta e nao deve executar nenhum clique.
    telaJaAberta := CriarTelaAberturaProbe(false)
    telaJaAberta.Show("w480 h300")
    janelaJaAberta := "ahk_id " telaJaAberta.Hwnd
    if ControlGetEnabled(FFCV_REMESSA_BOTAO_ABRIR, janelaJaAberta)
        throw Error("Button4 desabilitado nao foi reconhecido")
    if (AcionarAberturaRemessa(janelaJaAberta) != "ja_aberta")
        throw Error("Remessa aberta recebeu outro desfecho")
    if (cliquesAbrirProbe != 0)
        throw Error("Button4 desabilitado disparou clique")
    telaJaAberta.Destroy()

    ; Habilitado significa fechada. O roteiro confirma Forms duas vezes,
    ; aceita o modal Sistema somente pelo &Não e espera a tela sair.
    telaFechada := CriarTelaAberturaProbe(true)
    telaFechada.Show("w480 h300")
    janelaFechada := "ahk_id " telaFechada.Hwnd
    AbrirProbeBotao.OnEvent("Click", AbrirRemessaAberturaProbe)
    if !ControlGetEnabled(FFCV_REMESSA_BOTAO_ABRIR, janelaFechada)
        throw Error("Button4 habilitado nao foi reconhecido")
    SetTimer(DispararAberturaSeCliqueSinteticoNaoAcionar, -100)
    if (AcionarAberturaRemessa(janelaFechada) != "aberta")
        throw Error("Remessa fechada nao concluiu abertura")
    if (JoinTextos(sequenciaAberturaProbe, "|") != "abrir|OK|OK|Não|saiu")
        throw Error("Sequencia de abertura divergiu: " JoinTextos(sequenciaAberturaProbe, "|"))
    if WinExist(MV_MODAL_FORMS) || WinExist(MV_MODAL_FECHAMENTO)
        throw Error("Modal conhecido permaneceu aberto")
    telaFechada.Destroy()

    ; A ausência do ClassNN medido é estado desconhecido; não há clique.
    telaSemEstado := Gui("+ToolWindow", "Praxis Probe Sem Button4")
    for numero in [1, 2, 3]
        telaSemEstado.AddButton(, "Botao " numero)
    telaSemEstado.Show("w480 h300")
    controleAusente := false
    try AcionarAberturaRemessa("ahk_id " telaSemEstado.Hwnd)
    catch TargetError
        controleAusente := true
    catch ErroFatal as erro {
        controleAusente := erro.What = "AcionarAberturaRemessa"
    }
    if !controleAusente
        throw Error("Button4 ausente nao foi reconhecido")
    if (cliquesAbrirProbe != 1)
        throw Error("Button4 desconhecido disparou clique")
    telaSemEstado.Destroy()

    ; Modal não classificado fica aberto e o fluxo falha sem presumir um clique.
    telaModalDesconhecido := CriarTelaAberturaProbe(true)
    telaModalDesconhecido.Show("w480 h300")
    AbrirProbeBotao.OnEvent("Click", AbrirModalDesconhecidoAberturaProbe)
    modalDesconhecido := false
    try AcionarAberturaRemessa("ahk_id " telaModalDesconhecido.Hwnd)
    catch ErroFatal as erro {
        modalDesconhecido := erro.What = "AguardarConclusaoAberturaRemessa"
            && InStr(erro.Message, "Modal desconhecido")
    }
    if !modalDesconhecido || !WinExist(MV_MODAL_MENSAGEM)
        throw Error("Modal desconhecido nao falhou fatalmente e intacto")
    if (cliquesAbrirProbe != 2)
        throw Error("Modal desconhecido recebeu acao adicional")

    FileAppend("OK: ffcv_remessa_abertura`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    RegistrarFalhaProbe(erro)
} finally {
    for titulo in [MV_MODAL_FORMS, MV_MODAL_FECHAMENTO, MV_MODAL_MENSAGEM] {
        if WinExist(titulo)
            WinClose(titulo)
    }
    for tela in [telaJaAberta, telaFechada, telaSemEstado, telaModalDesconhecido] {
        if IsObject(tela)
            try tela.Destroy()
    }
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(falhou ? 1 : 0)

MsgBox(falhou ? "FAIL: ffcv_remessa_abertura" : "OK: ffcv_remessa_abertura")
ExitApp(falhou ? 1 : 0)

CriarTelaAberturaProbe(habilitado, rotulo := FFCV_REMESSA_BOTAO_ABRIR_TEXTO) {
    global AbrirProbeBotao, sentinelaRemessaProbe
    tela := Gui("+ToolWindow", "Praxis Probe Remessa Abertura")
    for numero in [1, 2, 3]
        tela.AddButton(, "Botao " numero)
    AbrirProbeBotao := tela.AddButton(, rotulo)
    AbrirProbeBotao.Enabled := habilitado
    for numero in [5, 6, 7, 8, 9]
        tela.AddButton(, "Botao " numero)
    sentinelaRemessaProbe := tela.AddButton(, FFCV_REMESSA_BOTAO_INSERIR_TEXTO)
    return tela
}

AbrirRemessaAberturaProbe(*) {
    global cliquesAbrirProbe, sequenciaAberturaProbe
    cliquesAbrirProbe += 1
    sequenciaAberturaProbe.Push("abrir")
    CriarFormsAberturaProbe()
}

DispararAberturaSeCliqueSinteticoNaoAcionar(*) {
    global cliquesAbrirProbe
    if (cliquesAbrirProbe = 0)
        AbrirRemessaAberturaProbe()
}

CriarFormsAberturaProbe(*) {
    global popupAberturaProbe, formulariosConfirmadosProbe, atrasoFechamentoFormsProbe
    popupAberturaProbe := Gui("+ToolWindow", MV_MODAL_FORMS)
    hwndForms := popupAberturaProbe.Hwnd
    popupAberturaProbe.AddButton(, "&OK").OnEvent("Click"
        , (*) => ConfirmarFormsAberturaProbe(hwndForms))
    popupAberturaProbe.Show("w240 h120")
    atraso := formulariosConfirmadosProbe = 0 ? 1500 : 100
    SetTimer(() => ConfirmarFormsAberturaProbe(hwndForms), -atraso)
}

ConfirmarFormsAberturaProbe(hwndForms) {
    global popupAberturaProbe, formulariosConfirmadosProbe, sequenciaAberturaProbe
    if !WinExist("ahk_id " hwndForms)
        return
    formulariosConfirmadosProbe += 1
    sequenciaAberturaProbe.Push("OK")
    popupAberturaProbe.Destroy()
    if (formulariosConfirmadosProbe < 2)
        SetTimer(CriarFormsAberturaProbe, -100)
    else
        SetTimer(CriarSistemaAberturaProbe, -100)
}

CriarSistemaAberturaProbe(*) {
    global popupAberturaProbe
    popupAberturaProbe := Gui("+ToolWindow", MV_MODAL_FECHAMENTO)
    hwndSistema := popupAberturaProbe.Hwnd
    popupAberturaProbe.AddButton(, "&Não").OnEvent("Click"
        , (*) => ConfirmarSistemaAberturaProbe(hwndSistema))
    popupAberturaProbe.Show("w300 h120")
    SetTimer(() => ConfirmarSistemaAberturaProbe(hwndSistema), -100)
}

ConfirmarSistemaAberturaProbe(hwndSistema) {
    global popupAberturaProbe, sequenciaAberturaProbe
    if !WinExist("ahk_id " hwndSistema)
        return
    sequenciaAberturaProbe.Push("Não")
    popupAberturaProbe.Destroy()
    SetTimer(SairTelaAberturaProbe, -100)
}

SairTelaAberturaProbe(*) {
    global sentinelaRemessaProbe, sequenciaAberturaProbe
    sentinelaRemessaProbe.Text := "Tela saiu"
    sequenciaAberturaProbe.Push("saiu")
}

AbrirModalDesconhecidoAberturaProbe(*) {
    global cliquesAbrirProbe, popupAberturaProbe
    cliquesAbrirProbe += 1
    popupAberturaProbe := Gui("+ToolWindow", MV_MODAL_MENSAGEM)
    popupAberturaProbe.AddButton(, "Fechar")
    popupAberturaProbe.Show("w260 h120")
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: ffcv_remessa_abertura`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
