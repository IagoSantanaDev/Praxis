#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk

probe_marcador := A_Temp "\Praxis\modulos-" A_ScriptHwnd ".txt"
probe_pasta := A_Temp "\Praxis-modulos-" DllCall("GetCurrentProcessId") "-" A_TickCount
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
janelaTeste := Gui("+ToolWindow", "MOV DOC Sintetico")
janelaTeste.AddText(, "Janela sintetica para probe")

try {
    janelaTeste.Show("w240 h80")
    hwnd := janelaTeste.Hwnd
    if !IniciarExecucao("modulos_probe")
        throw Error("Nao iniciou execucao de probe")
    IniciarRegistroNaPasta(probe_pasta)
    janela := GarantirModulo("ahk_id " hwnd, "MOV DOC de teste"
        , Configuracao.EstabilidadeTelaMs, 1000)
    if (WinGetID(janela) != hwnd || !WinActive(janela))
        throw Error("GarantirModulo nao devolveu/ativou a janela encontrada")
    conteudo := FileRead(CaminhoLogAtual(), "UTF-8")
    if !LinhaTecnica(conteudo, "modulo"
        , "desfecho=aberto.*hwnd=" hwnd ".*modulo=`"MOV DOC de teste`".*prova=assinatura")
        throw Error("Modulo aberto nao gravou nome, desfecho, hwnd e prova: " conteudo)
    ; Ordem do caminho feliz: `modulo` primeiro, `tela` depois. A de modulo e a
    ; unica que sobrevive quando a espera de estabilidade falha.
    posicaoModulo := InStr(conteudo, "MV: modulo.")
    posicaoTela := InStr(conteudo, "MV: tela.")
    if !posicaoModulo || !posicaoTela || posicaoTela < posicaoModulo
        throw Error("Linha `modulo` nao veio antes da linha `tela`: " conteudo)

    ausenteCapturado := false
    try {
        GarantirModulo("ahk_id 0", "MOV DOC de teste", 50, 100)
    } catch ErroFatal as erro {
        ausenteCapturado := true
        if !InStr(erro.Message, "não está aberto")
            throw Error("Mensagem de modulo ausente incorreta")
    }
    if !ausenteCapturado
        throw Error("GarantirModulo aceitou janela ausente")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "modulo"
        , "desfecho=fechado.*modulo=`"MOV DOC de teste`".*prova=nenhuma")
        throw Error("Modulo fechado nao gravou desfecho=fechado")

    FileAppend("OK: modulos`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao("ociosa")
    janelaTeste.Destroy()
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: modulos")
ExitApp()

; Procura uma linha tecnica do tipo pedido e, dentro dela, o padrao. A ordem
; das chaves e a de percurso do Map, entao a asercao ancora no prefixo e
; procura os campos, nunca compara a linha inteira.
LinhaTecnica(conteudo, tipo, padrao) {
    return RegExMatch(conteudo, "m)^\[\d{2}:\d{2}:\d{2}\] MV: " tipo "\..*" padrao ".*$")
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: modulos`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}