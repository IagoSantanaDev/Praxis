#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova isolada do Tab que prepara o foco antes de escrever o caminho do XML.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\diario.ahk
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

probe_marcador := A_Temp "\Praxis\tiss_gravar_xml-" A_ScriptHwnd ".txt"
OnError(GravarFalhaProbe)
DirCreate(A_Temp "\Praxis")
visualizacaoProbe := false

try {
    tela := Gui("+ToolWindow", "Praxis Probe Gravar XML")
    tela.AddEdit()
    tela.AddButton(, "B1")
    tela.AddButton(, "B2")
    tela.AddButton(, "B3")
    botaoVisualizar := tela.AddButton(, "Visualizar")
    botaoVisualizar.OnEvent("Click", MarcarVisualizacaoProbe)
    tela.Show("w400 h240")
    janela := "ahk_id " tela.Hwnd
    if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        throw Error("Nao consegui ativar a tela sintetica de gravacao")
    ControlFocus(TISS_CAMPO_CAMINHO, janela)

    caminho := "C:\XML\516837.xml"
    GravarXml(janela, caminho)
    if (ControlGetText(TISS_CAMPO_CAMINHO, janela) != caminho)
        throw Error("GravarXml nao escreveu o caminho em Edit1")
    if !visualizacaoProbe
        throw Error("GravarXml nao acionou Visualizar XML")

    tela.Destroy()
    FileAppend("OK: tiss_gravar_xml`n", probe_marcador, "UTF-8")
} catch Any as erro {
    GravarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: tiss_gravar_xml")
ExitApp()

MarcarVisualizacaoProbe(*) {
    global visualizacaoProbe
    visualizacaoProbe := true
}

GravarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: tiss_gravar_xml`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
