#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk

probe_marcador := A_Temp "\Praxis\controles-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
probe_cliques := 0
probe_execucao_iniciada := false
clipboardSalvo := ClipboardAll()
modoMouseAnterior := CoordMode("Mouse", "Screen")
janelaTeste := Gui("+ToolWindow", "Praxis Probe Controles")
edicao := janelaTeste.AddEdit("x20 y20 w200 h24", "12345678")
checkbox := janelaTeste.AddCheckbox("x20 y55", "Recebido")
botao := janelaTeste.AddButton("x150 y55 w70 h24", "OK")
botao.OnEvent("Click", RegistrarClique)

try {
    janelaTeste.Show("w240 h100")
    janela := "ahk_id " janelaTeste.Hwnd
    if !IniciarExecucao("controles_probe")
        throw Error("Nao iniciou execucao de probe")
    probe_execucao_iniciada := true

    classeEdit := ControlGetClassNN(edicao.Hwnd)
    classeCheckbox := ControlGetClassNN(checkbox.Hwnd)
    classeBotao := ControlGetClassNN(botao.Hwnd)
    if !EscreverTexto(janela, classeEdit, "87654321")
        throw Error("EscreverTexto nao confirmou o valor no Edit sintetico")
    if (LerTexto(janela, classeEdit) != "87654321")
        throw Error("LerTexto devolveu valor incorreto")

    if (CheckboxHabilitado(janela, classeCheckbox) != 1 || LerCheckbox(janela, classeCheckbox) != 0)
        throw Error("Leitura inicial do checkbox sintetico incorreta")
    if !MarcarCheckbox(janela, classeCheckbox, true) || (LerCheckbox(janela, classeCheckbox) != 1)
        throw Error("MarcarCheckbox nao marcou o checkbox sintetico")
    if !MarcarCheckbox(janela, classeCheckbox, true) || (LerCheckbox(janela, classeCheckbox) != 1)
        throw Error("MarcarCheckbox alterou um checkbox que ja estava marcado")
    if !MarcarCheckbox(janela, classeCheckbox, false) || (LerCheckbox(janela, classeCheckbox) != 0)
        throw Error("MarcarCheckbox nao desmarcou o checkbox sintetico")
    if !MarcarCheckbox(janela, classeCheckbox, false) || (LerCheckbox(janela, classeCheckbox) != 0)
        throw Error("MarcarCheckbox alterou um checkbox que ja estava desmarcado")

    if !ClicarBotao(janela, classeBotao)
        throw Error("ClicarBotao nao encontrou o botao sintetico")
    if (probe_cliques != 1)
        throw Error("ClicarBotao nao acionou exatamente um evento Click")
    if (A_CoordModeMouse != "Screen")
        throw Error("ClicarBotao nao restaurou CoordMode Mouse")

    if (LerCampoPorClique(janela, 20, 20, valor => RegExMatch(valor, "^\d{8}$")) != "87654321")
        throw Error("LerCampoPorClique nao copiou o conteudo do Edit sintetico")
    if (A_CoordModeMouse != "Screen")
        throw Error("ClicarNaCelula nao restaurou CoordMode Mouse")

    FileAppend("OK: controles`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    A_Clipboard := clipboardSalvo
    CoordMode("Mouse", modoMouseAnterior)
    if probe_execucao_iniciada
        EncerrarExecucao("ociosa")
    janelaTeste.Destroy()
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: controles")
ExitApp()

RegistrarClique(controle, *) {
    global probe_cliques
    probe_cliques += 1
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: controles`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}