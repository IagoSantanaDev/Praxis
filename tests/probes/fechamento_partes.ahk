#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova as partes com janelas sinteticas. O MV nao esta aberto nesta maquina, e
; a imagem do log de erro precisa estar visivel para o ImageSearch acha-la: o
; probe copia o asset real para o lado dele e apaga no fim, porque o caminho de
; runtime e resolvido sob A_ScriptDir e aqui isso e tests\probes.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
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
telaAusente := "ahk_id 999999"
falhou := false

try {
    if !IniciarExecucao("fechamento_partes")
        throw Error("Nao iniciou execucao de probe")

    ; Sem FFCV na maquina, a entrada da tela ja aberta para no modulo.
    moduloAusente := false
    try {
        GarantirJanelaFechamento()
    } catch ErroFatal as erro {
        moduloAusente := true
        if (erro.What != "GarantirModulo" && erro.What != "GarantirJanelaFechamento")
            throw Error("FFCV ausente nao veio da garantia do modulo: " erro.What)
        if !InStr(erro.Message, "FFCV")
            throw Error("Falha do modulo nao nomeia o FFCV: " erro.Message)
    }
    if !moduloAusente
        throw Error("GarantirJanelaFechamento aceitou uma maquina sem FFCV")

    ; O teto conta voltas e recusa a que passa do limite.
    if (ContarVolta(0) != 1 || ContarVolta(3) != 4)
        throw Error("ContarVolta nao contou as voltas")
    tetoRecusado := false
    try {
        ContarVolta(FECHAMENTO_VOLTAS_CONFIRMACAO)
    } catch ErroFatal as erro {
        tetoRecusado := true
        if (erro.What != "ContarVolta" || !InStr(erro.Message, "não concluiu"))
            throw Error("Teto de voltas nao nomeou a causa: " erro.Message)
    }
    if !tetoRecusado
        throw Error("ContarVolta aceitou a volta acima do teto")

    ; Cada passo, com uma tela que nao existe, nomeia o proprio erro. Sem esse
    ; nome, o relato da rodada nao diz onde parou.
    casos := [
        ["InformarRemessa", () => InformarRemessa(telaAusente, "516837")],
        ["CopiarRemessaExistente", () => CopiarRemessaExistente(telaAusente)],
        ["InformarDatas", () => InformarDatas(telaAusente, "01/01/2026", "31/12/2026")],
        ["MarcarSemFaturas", () => MarcarSemFaturas(telaAusente)],
        ["ConfirmarEntrega", () => ConfirmarEntrega(telaAusente)],
        ["TextoPopupFechamento", () => TextoPopupFechamento("ahk_id " telaAusente)],
        ["AbrirAtendimentos", () => AbrirAtendimentos(telaAusente)],
        ["FecharTelaFechamento", () => FecharTelaFechamento(telaAusente)]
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

    ; O popup do fechamento e lido antes do OK: a mesma janela que confirma
    ; carrega erro, e fecha-la sem ler engolia o erro em silencio.
    telaPopupErro := Gui("+ToolWindow", "Sistema de Faturamento de Contas de Convênio")
    telaPopupErro.AddText(, "Erro: remessa já fechada")
    telaPopupErro.AddButton(, "OK")
    telaPopupErro.Show("w320 h120")
    janelaPopupErro := "ahk_id " telaPopupErro.Hwnd
    recusaCapturada := false
    try {
        TextoPopupFechamento(janelaPopupErro)
    } catch ErroFatal as erro {
        recusaCapturada := true
        if (erro.What != "TextoPopupFechamento")
            throw Error("Recusa do popup de erro nao nomeou o passo: " erro.What)
        if !InStr(erro.Message, "remessa já fechada")
            throw Error("A mensagem da recusa nao trouxe o texto do popup: " erro.Message)
    }
    if !recusaCapturada
        throw Error("Popup com texto de erro foi aceito como confirmacao")
    ; O OK nao e clicado: o popup fica na tela para o operador ler.
    if !WinExist(janelaPopupErro)
        throw Error("O fluxo fechou o popup de erro antes de ler")
    fechamentoErrou := false
    try {
        FecharPopupFechamento(telaPopupErro.Hwnd)
    } catch ErroFatal as erro {
        fechamentoErrou := true
        if (erro.What != "TextoPopupFechamento")
            throw Error("FecharPopupFechamento seguiu com o popup de erro: " erro.What)
    }
    if !fechamentoErrou
        throw Error("FecharPopupFechamento aceitou o popup de erro")
    if !WinExist(janelaPopupErro)
        throw Error("FecharPopupFechamento fechou o popup de erro sem ler")
    telaPopupErro.Destroy()

    ; Sem texto legivel tambem nao e confirmacao.
    telaPopupMudo := Gui("+ToolWindow", "Sistema de Faturamento de Contas de Convênio")
    telaPopupMudo.Show("w320 h120")
    mudoRecusado := false
    try {
        TextoPopupFechamento("ahk_id " telaPopupMudo.Hwnd)
    } catch ErroFatal as erro {
        mudoRecusado := true
        if (erro.What != "TextoPopupFechamento" || !InStr(erro.Message, "sem texto"))
            throw Error("Popup sem texto nao nomeou a causa: " erro.Message)
    }
    if !mudoRecusado
        throw Error("Popup sem texto foi aceito como confirmacao")
    telaPopupMudo.Destroy()

    ; Confirmacao: o texto e devolvido e o passo fecha o popup pelo OK.
    telaPopupOk := Gui("+ToolWindow", "Sistema de Faturamento de Contas de Convênio")
    telaPopupOk.AddText(, "Fechamento realizado com sucesso")
    telaPopupOk.AddButton(, "OK").OnEvent("Click", (*) => telaPopupOk.Destroy())
    telaPopupOk.Show("w320 h120")
    janelaPopupOk := "ahk_id " telaPopupOk.Hwnd
    textoLido := TextoPopupFechamento(janelaPopupOk)
    if !InStr(textoLido, "Fechamento realizado")
        throw Error("Texto de confirmacao nao foi devolvido: " textoLido)
    if !FecharPopupFechamento(telaPopupOk.Hwnd)
        throw Error("FecharPopupFechamento recusou o popup de confirmacao")
    if WinExist(janelaPopupOk)
        throw Error("O popup de confirmacao nao foi fechado pelo OK")
    telaPopupOk.Destroy()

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

    ; Com a imagem visivel, o fluxo reage a cada volta e acerta o teto: prova o
    ; ramo "ainda nao terminou" e o limite, no mesmo caminho.
    telaComImagem := Gui("+ToolWindow", "Praxis Probe Fechamento Imagem")
    telaComImagem.BackColor := "0xFFFFFF"
    telaComImagem.AddPicture("", imagemProbe)
    telaComImagem.AddButton(, "Retorna")
    telaComImagem.Show("w400 h300")
    janelaComImagem := "ahk_id " telaComImagem.Hwnd
    if !TrazerAFrente(janelaComImagem, Configuracao.TimeoutControle)
        throw Error("Nao consegui ativar a janela com a imagem")
    if !LogDeErroVisivel(janelaComImagem, imagemProbe)
        throw Error("A imagem exibida na janela sintetica nao foi encontrada pelo ImageSearch")
    loopComImagemRecusado := false
    try {
        AguardarConclusaoFechamento(janelaComImagem)
    } catch ErroFatal as erro {
        loopComImagemRecusado := true
        if (erro.What != "ContarVolta")
            throw Error("O loop com a imagem na tela parou por outro motivo: " erro.Message)
    }
    if !loopComImagemRecusado
        throw Error("O loop aceitou uma tela que nunca conclui")
    telaComImagem.Destroy()

    ; Sem a imagem, o mesmo loop conclui — e so depois da ausencia estavel, que
    ; e o que separa o fim do fechamento de um redraw.
    telaSemImagem := Gui("+ToolWindow", "Praxis Probe Fechamento Ausencia")
    telaSemImagem.BackColor := "0xFFFFFF"
    telaSemImagem.Show("w400 h300")
    janelaSemImagem := "ahk_id " telaSemImagem.Hwnd
    if !TrazerAFrente(janelaSemImagem, Configuracao.TimeoutControle)
        throw Error("Nao consegui ativar a janela sem a imagem")
    inicio := A_TickCount
    if !AguardarConclusaoFechamento(janelaSemImagem)
        throw Error("O loop nao concluiu sem a imagem na tela")
    decorrido := A_TickCount - inicio
    if (decorrido < FECHAMENTO_AUSENCIA_LOG_ERRO_MS)
        throw Error("O loop concluiu antes da ausencia estavel: " decorrido " ms")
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