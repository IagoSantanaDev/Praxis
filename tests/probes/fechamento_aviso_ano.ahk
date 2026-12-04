#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova o aviso de ano divergente do fechamento sem MV. O popup tem o mesmo
; título do popup final, mas chega antes do Button10 e o OK é Button1.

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
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\fechar_remessa\constantes.ahk
#Include ..\..\lib\telas\fechar_remessa\auxiliares.ahk

probe_marcador := A_Temp "\Praxis\fechamento_aviso_ano-" A_ScriptHwnd ".txt"
OnError(GravarFalhaProbe)
DirCreate(A_Temp "\Praxis")

pastaImagemProbe := A_ScriptDir "\ImageSearch"
imagemProbe := pastaImagemProbe "\fechamento_aviso_ano.png"
DirCreate(pastaImagemProbe)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_modal_info.png", imagemProbe, 1)
MV_MODAL_FECHAMENTO := "Sistema de Faturamento de Contas de Convênio"
falhou := false

try {
    if !IniciarExecucao("fechamento_aviso_ano")
        throw Error("Nao iniciou execucao de probe")

    ; O aviso direto é o mesmo fechamento que o fluxo faz depois do Enter.
    telaAviso := CriarAvisoAnoProbe()
    hwndAviso := telaAviso.Hwnd
    if !FecharAvisoAnoFechamento(hwndAviso, "Probe")
        throw Error("O aviso de ano divergente nao foi fechado")
    if WinExist("ahk_id " hwndAviso)
        throw Error("O aviso de ano divergente permaneceu aberto")

    ; Data do ano vigente: nenhum aviso, só a espera do campo.
    telaCampo := CriarTelaCampoProbe(imagemProbe)
    if !AguardarCampoFechamento("ahk_id " telaCampo.Hwnd, imagemProbe, false, "Probe")
        throw Error("A espera do campo sem aviso de ano falhou")
    telaCampo.Destroy()

    ; Data de outro ano: o aviso é fechado antes de a imagem do campo aparecer.
    telaCampoComAviso := CriarTelaCampoProbe(imagemProbe)
    telaAvisoDepois := CriarAvisoAnoProbe()
    hwndAvisoDepois := telaAvisoDepois.Hwnd
    if !AguardarCampoFechamento("ahk_id " telaCampoComAviso.Hwnd
        , imagemProbe, true, "Probe")
        throw Error("A espera do campo com aviso de ano falhou")
    if WinExist("ahk_id " hwndAvisoDepois)
        throw Error("O aviso de ano divergente nao fechou antes do campo")
    telaCampoComAviso.Destroy()

    FileAppend("OK: fechamento_aviso_ano`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    GravarFalhaProbe(erro)
} finally {
    if DirExist(pastaImagemProbe)
        DirDelete(pastaImagemProbe, true)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(falhou ? 1 : 0)

MsgBox(falhou ? "FAIL: fechamento_aviso_ano" : "OK: fechamento_aviso_ano")
ExitApp()

CriarAvisoAnoProbe() {
    global telaAvisoAnoProbe
    telaAvisoAnoProbe := Gui("+ToolWindow", "Sistema de Faturamento de Contas de Convênio")
    telaAvisoAnoProbe.AddButton("w80", "&OK").OnEvent("Click", FecharAvisoAnoProbe)
    telaAvisoAnoProbe.Show("w320 h120")
    return telaAvisoAnoProbe
}

FecharAvisoAnoProbe(*) {
    global telaAvisoAnoProbe
    telaAvisoAnoProbe.Destroy()
}

CriarTelaCampoProbe(imagem) {
    tela := Gui("+ToolWindow", "Praxis Probe Campo")
    tela.BackColor := "0xFFFFFF"
    tela.AddPicture("x10 y40", imagem)
    tela.Show("w320 h160")
    return tela
}

GravarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: fechamento_aviso_ano`n" detalhe "`n", probe_marcador, "UTF-8")
}
