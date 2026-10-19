#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\imagens.ahk

probe_marcador := A_Temp "\Praxis\imagens-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
raiz := ObterCaminhoCompleto(A_ScriptDir "\..\..")
janelaTeste := Gui("+ToolWindow", "Praxis Probe Imagens")
imagemConsulta := ResolverCaminhoImagem([raiz "\assets\mv\mv_consulta.png"])
imagemSalvou := ResolverCaminhoImagem([raiz "\assets\mv\mv_salvo.png"])
controleImagem := janelaTeste.AddPicture("x20 y20", imagemConsulta)
; Janela separada para os testes de confirmacao atrasada: a janela do
; AguardarImagem acima ja esta em uso.
janelaImagem := Gui("+ToolWindow", "Praxis Probe Clique Engolido")
controleImagemEngolido := janelaImagem.AddPicture("x20 y20", imagemConsulta)
controleImagemEngolido.Visible := false
controleImagemAposCliqueIncerto := janelaImagem.AddPicture("x20 y50", imagemSalvou)
controleImagemAposCliqueIncerto.Visible := false

try {
    janelaTeste.Show("w400 h100")
    janela := "ahk_id " janelaTeste.Hwnd
    if !IniciarExecucao("imagens_probe")
        throw Error("Nao iniciou execucao de probe")

    try {
        CaminhoImagemMv("registro_salvou")
        throw Error("CaminhoImagemMv ainda expoe o slot sem consumidor registro_salvou")
    } catch ValueError as erro {
        if (erro.What != "CaminhoImagemMv" || erro.Extra != "registro_salvou")
            throw Error("Slot removido nao foi recusado com o contexto esperado")
    } catch ErroFatal as erro {
        throw Error("CaminhoImagemMv ainda resolve o slot removido: " erro.Message)
    }

    tipoNaoTextualCapturado := false
    try {
        CaminhoImagemMv(123)
    } catch ValueError as erro {
        tipoNaoTextualCapturado := true
        if (erro.Message != "Imagem do MV desconhecida"
            || erro.What != "CaminhoImagemMv" || erro.Extra != 123)
            throw Error("Tipo de imagem nao textual perdeu o contexto")
    }
    if !tipoNaoTextualCapturado
        throw Error("CaminhoImagemMv aceitou um tipo nao textual")

    modoPixelAnterior := CoordMode("Pixel", "Screen")
    if (AguardarImagem(janela, [imagemConsulta], [0, 0, 399, 99], 1000) != 1)
        throw Error("ImageSearch nao encontrou a imagem exibida na GUI sintetica")
    if (A_CoordModePixel != "Screen")
        throw Error("AguardarImagem nao restaurou CoordMode Pixel")

    if (AguardarImagem(janela, [imagemSalvou], [0, 0, 399, 99], 60) != 0)
        throw Error("AguardarImagem deveria retornar 0 no timeout sem correspondencia")
    if (A_CoordModePixel != "Screen")
        throw Error("AguardarImagem nao restaurou CoordMode Pixel apos timeout")

    erroCapturado := false
    try ResolverCaminhoImagem([A_Temp "\Praxis\imagem_inexistente.png"])
    catch ErroFatal
        erroCapturado := true
    if !erroCapturado
        throw Error("ResolverCaminhoImagem aceitou caminho ausente")

    ; ─── ClicarEConferir ────────────────────────────────────────────────────
    ; O ImageSearch exige a janela ativa, e o probe nao pode depender de foco
    ; herdado: o lambda traz a janela para frente, como o ClicarBotao faz.
    area := [0, 0, 399, 99]
    if !ClicarEConferir(janela, () => TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        , [imagemConsulta], area, 3000)
        throw Error("ClicarEConferir nao aceitou a imagem que ja estava na tela")

    ; O clique NAO e repetido, e este e o contrato, nao um detalhe de
    ; implementacao. Os passos que usam ClicarEConferir incluem SalvarRemessa,
    ; CriarRemessaNova, ExcluirRemessaVazia e AvancarBloco, e repetir o clique
    ; ali produz remessa duplicada, bloco pulado ou exclusao da remessa
    ; seguinte. A versao que repetia usava uma janela curta de verificacao por
    ; tentativa dentro de um prazo maior; hoje nao ha janela, o prazo do
    ; chamador e a espera unica pela imagem. Com prazo de 1500 ms, ela clicava
    ; duas vezes; aqui tem de clicar uma so.
    janelaImagem.Show("w400 h100")
    janelaImagemId := "ahk_id " janelaImagem.Hwnd

    ; A imagem nunca aparece: o passo para no prazo do chamador, e nao no prazo
    ; de uma tentativa. Uma espera que respeitasse so a janela curta
    ; reprovaria aqui em um quarto de segundo.
    inicio := A_TickCount
    probe_tentativas := 0
    if ClicarEConferir(janelaImagemId, () => ContarTentativas(janelaImagemId)
        , [imagemSalvou], area, 1500)
        throw Error("ClicarEConferir aceitou imagem que nunca aparece")
    decorrido := A_TickCount - inicio
    if (decorrido < 1500)
        throw Error("ClicarEConferir parou antes do prazo do chamador: " decorrido " ms")
    if (probe_tentativas != 1)
        throw Error("ClicarEConferir clicou " probe_tentativas
            " vez(es) sem confirmacao; o contrato e uma so")

    ; Um resultado incerto do comando nao cancela a espera: a tela pode ter
    ; aplicado a acao antes de ControlClick reportar falha.
    probe_tentativas := 0
    inicio := A_TickCount
    if !ClicarEConferir(janelaImagemId
        , () => AgendarImagemAposCliqueIncerto(janelaImagemId)
        , [imagemSalvou], area, 1500)
        throw Error("ClicarEConferir ignorou a imagem que apareceu apos retorno falso")
    decorrido := A_TickCount - inicio
    if (decorrido < 200)
        throw Error("ClicarEConferir aceitou antes da imagem atrasada: " decorrido " ms")
    if (probe_tentativas != 1)
        throw Error("ClicarEConferir repetiu o comando incerto: " probe_tentativas)
    controleImagemAposCliqueIncerto.Visible := false

    FileAppend("OK: imagens`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    CoordMode("Pixel", modoPixelAnterior)
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao("ociosa")
    janelaImagem.Destroy()
    janelaTeste.Destroy()
}

; O comando e contabilizado uma vez; sem a imagem, a espera deve chegar ao
; prazo sem repetir um clique potencialmente destrutivo.
ContarTentativas(janela) {
    global probe_tentativas
    probe_tentativas += 1
    TrazerAFrente(janela, Configuracao.TimeoutControleMs)
    return true
}

AgendarImagemAposCliqueIncerto(janela) {
    global probe_tentativas, controleImagemAposCliqueIncerto
    probe_tentativas += 1
    TrazerAFrente(janela, Configuracao.TimeoutControleMs)
    SetTimer(() => MostrarImagemAposCliqueIncerto(), -250)
    return false
}

MostrarImagemAposCliqueIncerto() {
    global controleImagemAposCliqueIncerto
    controleImagemAposCliqueIncerto.Visible := true
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: imagens")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: imagens`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}