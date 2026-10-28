#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova as partes com janelas sinteticas. O MV nao esta aberto nesta maquina, e
; a imagem do log de erro precisa estar visivel para o ImageSearch acha-la: o
; probe copia o asset real para o lado dele e apaga no fim, porque o caminho de
; runtime e resolvido sob A_ScriptDir e aqui isso e tests\probes.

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
#Include ..\..\lib\telas\janela_impressao\constantes.ahk
#Include ..\..\lib\telas\fechar_remessa\constantes.ahk
#Include ..\..\lib\telas\fechar_remessa\auxiliares.ahk
#Include ..\..\lib\telas\fechar_remessa\partes.ahk

probe_marcador := A_Temp "\Praxis\fechamento_partes-" A_ScriptHwnd ".txt"
OnError(GravarFalhaProbe)
DirCreate(A_Temp "\Praxis")

pastaImagemProbe := A_ScriptDir "\ImageSearch"
imagemProbe := pastaImagemProbe "\log_erro.png"
DirCreate(pastaImagemProbe)
FileCopy(A_ScriptDir "\..\..\assets\fechar_remessa\log_erro.png", imagemProbe, 1)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_modal_aviso.png", pastaImagemProbe "\mv_modal_aviso.png", 1)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_modal_info.png", pastaImagemProbe "\mv_modal_info.png", 1)
telaAusente := "ahk_id 999999"
falhou := false
MV_MODAL_FECHAMENTO := "Sistema de Faturamento de Contas de Convênio"
IMPRESSAO_JANELA_RELATORIO := "Praxis Probe Relatorio"

try {
    if !IniciarExecucao("fechamento_partes")
        throw Error("Nao iniciou execucao de probe")

    ; Cada passo, com uma tela que nao existe, nomeia o proprio erro. Sem esse
    ; nome, o relato da rodada nao diz onde parou.
    casos := [
        ["InformarRemessa", () => InformarRemessa(telaAusente, "516837")],
        ["InformarDatas", () => InformarDatas(telaAusente, "01/01/2026", "31/12/2026")],
        ["MarcarSemFaturas", () => MarcarSemFaturas(telaAusente)],
        ["ConfirmarEntrega", () => ConfirmarEntrega(telaAusente)],
        ["TextoPopupFechamento", () => TextoPopupFechamento("ahk_id " telaAusente)],
        ["AbrirAtendimentos", () => AbrirAtendimentos(telaAusente)],
        ["FecharTelaFechamento", () => FecharTelaFechamento(telaAusente, Map())]
    ]
    for caso in casos {
        capturou := false
        try caso[2]()
        catch ErroFatal as erro {
            capturou := true
            if (erro.What != caso[1])
                throw Error(caso[1] " nao nomeou o proprio passo: " erro.What)
        }
        if !capturou
            throw Error(caso[1] " aceitou uma tela que nao existe")
    }

    ; Popup desconhecido continua fatal, sem ser fechado.
    telaPopupMudo := Gui("+ToolWindow", "Sistema de Faturamento de Contas de Convênio")
    telaPopupMudo.Show("w320 h120")
    mudoRecusado := false
    try {
        TextoPopupFechamento("ahk_id " telaPopupMudo.Hwnd)
    } catch ErroFatal as erro {
        mudoRecusado := true
        if (erro.What != "TextoPopupFechamento" || !InStr(erro.Message, "imagem desconhecida"))
            throw Error("Popup sem imagem nao nomeou a causa: " erro.Message)
    }
    if !mudoRecusado
        throw Error("Popup sem texto foi aceito como confirmacao")
    telaPopupMudo.Destroy()

    telaFechamento := Gui("+ToolWindow", "Praxis Probe Tela Fechamento")
    telaFechamento.Show("w400 h200")
    janelaFechamento := "ahk_id " telaFechamento.Hwnd

    ; Aviso deve ser dispensado duas vezes; a segunda janela e aberta pelo
    ; callback do primeiro OK, como ocorre no protocolo do MV.
    popupAvisoInicial := CriarPopupFechamentoProbe("aviso", FecharPrimeiroAvisoProbe)
    popupAvisoRepetido := 0
    if (AguardarConclusaoFechamento(janelaFechamento) != "aviso")
        throw Error("O popup de aviso nao concluiu o protocolo")
    if WinExist(MV_MODAL_FECHAMENTO)
        throw Error("O segundo popup de aviso permaneceu aberto")
    telaFechamento.Destroy()

    ; Informação fecha uma vez e retorna à tela normal.
    telaFechamentoInfo := Gui("+ToolWindow", "Praxis Probe Tela Fechamento Info")
    telaFechamentoInfo.Show("w400 h200")
    janelaFechamentoInfo := "ahk_id " telaFechamentoInfo.Hwnd
    popupInfo := CriarPopupFechamentoProbe("info", FecharPopupInfoComRelatorioAdiadoProbe)
    if (AguardarConclusaoFechamento(janelaFechamentoInfo) != "info")
        throw Error("O popup de informacao nao concluiu o protocolo")
    if WinExist(MV_MODAL_FECHAMENTO)
        throw Error("O popup de informacao permaneceu aberto")
    if !WinExist(IMPRESSAO_JANELA_RELATORIO)
        throw Error("O relatorio que abriu depois do retorno estavel nao foi reconhecido")
    WinClose(IMPRESSAO_JANELA_RELATORIO)
    telaFechamentoInfo.Destroy()

    ; A janela de fechamento precisa recuperar o foco se outra janela o tomar
    ; durante a espera de estabilidade depois que o popup fechar.
    telaFechamentoFoco := Gui("+ToolWindow", "Praxis Probe Tela Fechamento Foco")
    telaFechamentoFoco.Show("w400 h200")
    janelaFechamentoFoco := "ahk_id " telaFechamentoFoco.Hwnd
    janelaConcorrenteProbe := Gui("+ToolWindow", "Praxis Probe Janela Concorrente")
    focoConcorrenteProbe := false
    popupInfo := CriarPopupFechamentoProbe("info", FecharPopupInfoComJanelaConcorrenteProbe)
    if (AguardarConclusaoFechamento(janelaFechamentoFoco) != "info")
        throw Error("O popup nao concluiu quando outra janela tomou o foco")
    if !focoConcorrenteProbe
        throw Error("A janela concorrente nao tomou o foco durante a estabilizacao")
    if !WinActive(janelaFechamentoFoco)
        throw Error("A tela de fechamento nao recuperou o foco depois do popup")
    telaFechamentoFoco.Destroy()
    janelaConcorrenteProbe.Destroy()

    ; Com popup de informação, Button3 precisa estar habilitado para abrir
    ; Atendimentos; estado desabilitado não substitui o aviso do popup.
    telaAtendimentosDesabilitado := CriarTelaAtendimentosProbe(false)
    desabilitadoFatal := false
    try {
        AbrirAtendimentos("ahk_id " telaAtendimentosDesabilitado.Hwnd)
    } catch ErroFatal as erro {
        desabilitadoFatal := erro.What = "AbrirAtendimentos"
    }
    if !desabilitadoFatal
        throw Error("Atendimentos desabilitado sem popup de aviso nao foi fatal")
    telaAtendimentosDesabilitado.Destroy()

    ; Habilitado permite o clique e o fluxo espera a janela do relatório.
    telaAtendimentosHabilitado := CriarTelaAtendimentosProbe(true)
    if !AbrirAtendimentos("ahk_id " telaAtendimentosHabilitado.Hwnd)
        throw Error("Atendimentos habilitado nao abriu o relatorio")
    if !WinExist(IMPRESSAO_JANELA_RELATORIO)
        throw Error("O relatorio nao ficou aberto depois de Atendimentos")
    WinClose(IMPRESSAO_JANELA_RELATORIO)
    telaAtendimentosHabilitado.Destroy()

    ; Um estado desabilitado transitório após popup de informação não pode ser
    ; confundido com remessa já fechada; o fluxo espera Button3 estabilizar.
    telaAtendimentosTransitorio := CriarTelaAtendimentosProbe(false)
    janelaAtendimentosTransitorioProbe := "ahk_id " telaAtendimentosTransitorio.Hwnd
    SetTimer(AtivarAtendimentosTransitorioProbe, -100)
    if !AbrirAtendimentos(janelaAtendimentosTransitorioProbe)
        throw Error("Atendimentos desabilitado transitoriamente foi tratado como remessa fechada")
    WinClose(IMPRESSAO_JANELA_RELATORIO)
    telaAtendimentosTransitorio.Destroy()

    ; Quando o log aparece, Retorna precisa ser clicado e a imagem deve sumir
    ; antes de o fluxo consultar o estado de Button3.
    telaComLog := Gui("+ToolWindow", "Praxis Probe Log Erro")
    imagemLogRetornaProbe := telaComLog.AddPicture("x10 y40", imagemProbe)
    telaComLog.AddButton(, "Retorna").OnEvent("Click", OcultarLogErroProbe)
    telaComLog.AddButton(, "2")
    telaComLog.AddButton(, "Atendimentos").Enabled := false
    telaComLog.Show("w400 h300")
    janelaComLog := "ahk_id " telaComLog.Hwnd
    cliquesRetornaProbe := 0
    if !Aguardar(() => LogDeErroVisivel(janelaComLog, imagemProbe), 2000)
        throw Error("A imagem de log nao apareceu na tela sintetica")
    if AbrirAtendimentos(janelaComLog, false)
        throw Error("A verificacao da imagem abriu Atendimentos")
    if (cliquesRetornaProbe != 1 || LogDeErroVisivel(janelaComLog, imagemProbe))
        throw Error("Retorna nao removeu a imagem de erro antes do proximo passo")
    telaComLog.Destroy()

    ; A tela que o fluxo abre precisa do MV: com uma janela sintetica o atalho
    ; vai e a tela nunca chega.
    telaAbertura := Gui("+ToolWindow", "Praxis Probe Abertura")
    telaAbertura.AddText(, "sem MV")
    telaAbertura.Show("w200 h100")
    aberturaRecusada := false
    try {
        AbrirTelaFechamento("ahk_id " telaAbertura.Hwnd)
    } catch ErroFatal as erro {
        aberturaRecusada := true
        if (!InStr(erro.Message, "não apareceu") && !InStr(erro.Message, "não estabilizou"))
            throw Error("Tela que nunca abre nao nomeou a causa: " erro.Message)
    }
    if !aberturaRecusada
        throw Error("AbrirTelaFechamento aceitou uma tela que nunca abriu")
    telaAbertura.Destroy()

    ; Prova que a imagem do log continua sendo encontrada na tela do MV.
    telaComImagem := Gui("+ToolWindow", "Praxis Probe Fechamento Imagem")
    telaComImagem.BackColor := "0xFFFFFF"
    telaComImagem.AddPicture("x10 y40", imagemProbe)
    telaComImagem.AddButton(, "Retorna")
    telaComImagem.Show("w400 h300")
    janelaComImagem := "ahk_id " telaComImagem.Hwnd
    if !TrazerAFrente(janelaComImagem, Configuracao.TimeoutControleMs)
        throw Error("Nao consegui ativar a janela com a imagem")
    ; A repetição é do lado da janela de prova, não do fluxo: LogDeErroVisivel
    ; varre uma vez só (prazo zero), e uma varredura logo apos o Show() erra na
    ; pintura da imagem — medido: 1 reprovação em 3 execuções com a chamada
    ; única. O que se prova aqui é que a imagem está na tela e é encontrada.
    if !Aguardar(() => LogDeErroVisivel(janelaComImagem, imagemProbe), 2000)
        throw Error("A imagem exibida na janela sintetica nao foi encontrada pelo ImageSearch")
    telaComImagem.Destroy()

    ; A ausencia inicial leva direto à consulta de Button3, sem inferir que o
    ; fechamento concluiu apenas por uma espera.
    telaSemImagem := Gui("+ToolWindow", "Praxis Probe Fechamento Ausencia")
    telaSemImagem.AddButton(, "1")
    telaSemImagem.AddButton(, "2")
    telaSemImagem.AddButton(, FECHAMENTO_ROTULO_ATENDIMENTOS).Enabled := false
    telaSemImagem.BackColor := "0xFFFFFF"
    telaSemImagem.Show("w400 h300")
    janelaSemImagem := "ahk_id " telaSemImagem.Hwnd
    if !TrazerAFrente(janelaSemImagem, Configuracao.TimeoutControleMs)
        throw Error("Nao consegui ativar a janela sem a imagem")
    if AbrirAtendimentos(janelaSemImagem, false)
        throw Error("A verificacao sem imagem abriu Atendimentos")
    if (EstadoBotaoAtendimentos(janelaSemImagem) != "desabilitado")
        throw Error("Button3 desabilitado nao foi identificado")
    telaSemImagem.Destroy()

    FileAppend("OK: fechamento_partes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    GravarFalhaProbe(erro)
} finally {
    ; A pasta dos assets inteira, recursiva: apagar o PNG por nome deixava a
    ; pasta vazia dentro do repositório, e a lista de nomes quebra a cada
    ; renome de imagem (1.54).
    if DirExist(pastaImagemProbe)
        DirDelete(pastaImagemProbe, true)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(falhou ? 1 : 0)

MsgBox(falhou ? "FAIL: fechamento_partes" : "OK: fechamento_partes")
ExitApp()

; Só grava o marcador: sair daqui com ExitApp pularia o bloco finally e deixaria
; a imagem copiada dentro do repositorio.
GravarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: fechamento_partes`n" detalhe "`n", probe_marcador, "UTF-8")
}

CriarPopupFechamentoProbe(tipo, callback) {
    global pastaImagemProbe
    popup := Gui("+ToolWindow", "Sistema de Faturamento de Contas de Convênio")
    popup.AddPicture("", pastaImagemProbe "\mv_modal_" tipo ".png")
    popup.AddButton(, "OK").OnEvent("Click", callback)
    popup.Show("w320 h160")
    return popup
}

FecharPrimeiroAvisoProbe(*) {
    global popupAvisoInicial
    popupAvisoInicial.Destroy()
    SetTimer(CriarSegundoAvisoProbe, -100)
}

CriarSegundoAvisoProbe(*) {
    global popupAvisoRepetido
    popupAvisoRepetido := CriarPopupFechamentoProbe("aviso", FecharSegundoAvisoProbe)
}

FecharSegundoAvisoProbe(*) {
    global popupAvisoRepetido
    popupAvisoRepetido.Destroy()
}

FecharPopupInfoProbe(*) {
    global popupInfo
    popupInfo.Destroy()
}

FecharPopupInfoComRelatorioAdiadoProbe(*) {
    global popupInfo
    popupInfo.Destroy()
    SetTimer(AbrirRelatorioProbe, -100)
}

FecharPopupInfoComJanelaConcorrenteProbe(*) {
    global popupInfo
    popupInfo.Destroy()
    SetTimer(AtivarJanelaConcorrenteProbe, -150)
}

AtivarJanelaConcorrenteProbe(*) {
    global janelaConcorrenteProbe, focoConcorrenteProbe
    janelaConcorrenteProbe.AddText(, "outra janela")
    janelaConcorrenteProbe.Show("w320 h160")
    focoConcorrenteProbe := WinActive("ahk_id " janelaConcorrenteProbe.Hwnd)
}

CriarTelaAtendimentosProbe(habilitado) {
    global botaoAtendimentosTransitorioProbe
    tela := Gui("+ToolWindow", "Praxis Probe Atendimentos")
    tela.AddButton(, "1")
    tela.AddButton(, "2")
    botao := tela.AddButton(, FECHAMENTO_ROTULO_ATENDIMENTOS)
    botao.Enabled := habilitado
    if !habilitado
        botaoAtendimentosTransitorioProbe := botao
    botao.OnEvent("Click", AbrirRelatorioProbe)
    tela.Show("w400 h300")
    return tela
}

AbrirRelatorioProbe(*) {
    global IMPRESSAO_JANELA_RELATORIO, relatorioProbe
    relatorioProbe := Gui("+ToolWindow", IMPRESSAO_JANELA_RELATORIO)
    relatorioProbe.Show("w320 h160")
}

AtivarAtendimentosTransitorioProbe(*) {
    global botaoAtendimentosTransitorioProbe
    botaoAtendimentosTransitorioProbe.Enabled := true
}

OcultarLogErroProbe(*) {
    global imagemLogRetornaProbe, cliquesRetornaProbe
    cliquesRetornaProbe += 1
    imagemLogRetornaProbe.Visible := false
}

; Dublês: o fechamento usa a impressão existente ou o fluxo dedicado da
; remessa já fechada; este probe não executa o ramo dedicado.
ImprimirRelatorioAtendimentos() {
    throw Error("ImprimirRelatorioAtendimentos nao exercitado neste probe", "ImprimirRelatorioAtendimentos")
}

ConsultarEImprimirRelatorioDaRemessa(remessa) {
    throw Error("ConsultarEImprimirRelatorioDaRemessa nao exercitado neste probe"
        , "ConsultarEImprimirRelatorioDaRemessa")
}
