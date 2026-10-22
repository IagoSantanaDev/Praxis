#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\popups.ahk
#Include ..\..\lib\telas\baixa_documentos\constantes.ahk
#Include ..\..\lib\telas\baixa_documentos\auxiliares.ahk
#Include ..\..\lib\telas\baixa_documentos\partes.ahk

probe_marcador := A_Temp "\Praxis\baixa_partes-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
; Os dois assets da tela no layout de distribuição. Sem eles o ClicarEConferir
; nem chega a clicar: o caminho da imagem e resolvido antes do clique, e uma
; imagem ausente e instalacao quebrada, nao passo que falhou.
pastaImagemProbe := A_ScriptDir "\ImageSearch"
DirCreate(pastaImagemProbe)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_consulta.png"
    , pastaImagemProbe "\mv_consulta.png", 1)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_salvo.png"
    , pastaImagemProbe "\mv_salvo.png", 1)
janelaTeste := Gui("+ToolWindow", "Baixa Sintetica")
janelaTeste.AddEdit("x20 y20 w200 h24", "")
falhou := false

try {
    janelaTeste.Show("w260 h100")
    janela := "ahk_id " janelaTeste.Hwnd
    if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        throw Error("A janela sintetica da Baixa nao foi ativada")
    timeoutSegundos := Configuracao.TimeoutTelaMs / 1000
    if !IniciarExecucao("baixa_partes_probe")
        throw Error("Nao iniciou execucao de probe")
    IniciarRegistroNaPasta(A_Temp "\Praxis")

    imagemDesconhecidaCapturada := false
    try {
        CaminhoImagemBaixa("inexistente")
    } catch ValueError as erro {
        imagemDesconhecidaCapturada := true
        if (erro.Message != "Imagem da Baixa desconhecida"
            || erro.What != "CaminhoImagemBaixa" || erro.Extra != "inexistente")
            throw Error("Recusa da imagem desconhecida perdeu o contexto")
    }
    if !imagemDesconhecidaCapturada
        throw Error("CaminhoImagemBaixa aceitou tipo inexistente")

    consultaCapturada := false
    try {
        ConsultarProtocolo(janela, "1234567")
    } catch ErroFatal as erro {
        consultaCapturada := true
        if (erro.What != "ConsultarProtocolo" || !InStr(erro.Message, "consulta (F8)")
            || !InStr(erro.Message, "terminar em " timeoutSegundos " s."))
            throw Error("Falha de consulta nao foi convertida corretamente: What=" erro.What
                " Message=" erro.Message)
    }
    if !consultaCapturada
        throw Error("ConsultarProtocolo aceitou ausencia do botao F8")
    if (LerTexto(janela, "Edit1") != "1234567")
        throw Error("ConsultarProtocolo nao preencheu o campo antes da falha de F8")

    salvarCapturado := false
    try {
        SalvarBaixa(janela, "1234567")
    } catch ErroFatal as erro {
        salvarCapturado := true
        if (erro.What != "SalvarBaixa" || !InStr(erro.Message, "salvar (F10)"))
            throw Error("Falha de F10 nao foi convertida corretamente")
    }
    if !salvarCapturado
        throw Error("SalvarBaixa aceitou ausencia do botao F10")

    saidaCapturada := false
    try {
        SairDaBaixa(janela, Map())
    } catch ErroFatal as erro {
        saidaCapturada := true
        if (erro.What != "SairDaBaixa" || !InStr(erro.Message, "saída da tela"))
            throw Error("Falha de saida nao foi convertida corretamente")
    }
    if !saidaCapturada
        throw Error("SairDaBaixa aceitou ausencia do botao de saida")

    FileAppend("OK: baixa_partes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    RegistrarFalhaProbe(erro)
} finally {
    ; A pasta dos assets inteira, recursiva, e primeiro de tudo: qualquer coisa
    ; depois daqui pode lançar — `Destroy` numa janela já fechada lança — e o
    ; `finally` pula o resto. Apagar os PNG por nome deixa a pasta vazia dentro
    ; do repositório, e a lista de nomes quebra a cada renome de imagem (1.54).
    if DirExist(pastaImagemProbe)
        DirDelete(pastaImagemProbe, true)
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao("ociosa")
    janelaTeste.Destroy()
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(falhou ? 1 : 0)

MsgBox(falhou ? "FAIL: baixa_partes" : "OK: baixa_partes")
ExitApp()

; Só grava o marcador: sair daqui com ExitApp pularia o bloco finally e
; deixaria os PNG copiados dentro do repositório. Foi medido em 2026-10-16: com
; o ExitApp aqui, toda falha da tela de Baixa vazava os dois assets para
; `tests\probes\ImageSearch\`.
RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: baixa_partes`n" detalhe "`n", probe_marcador, "UTF-8")
}
