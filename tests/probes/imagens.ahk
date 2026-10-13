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
imagemConsulta := ResolverCaminhoImagem([raiz "\assets\baixa_documentos\baixa_consulta.png"])
imagemSalvou := ResolverCaminhoImagem([raiz "\assets\baixa_documentos\baixa_salvou.png"])
janelaTeste.AddPicture("x20 y20", imagemConsulta)

try {
    janelaTeste.Show("w400 h100")
    janela := "ahk_id " janelaTeste.Hwnd
    if !IniciarExecucao("imagens_probe")
        throw Error("Nao iniciou execucao de probe")

    modoPixelAnterior := CoordMode("Pixel", "Screen")
    if (AguardarImagem(janela, [imagemConsulta], [0, 0, 399, 99]) != 1)
        throw Error("ImageSearch nao encontrou a imagem exibida na GUI sintetica")
    if (A_CoordModePixel != "Screen")
        throw Error("AguardarImagem nao restaurou CoordMode Pixel")

    ; O prazo e o da propria AguardarImagem, entao este caso espera
    ; TimeoutTela inteiro. A guarda de foco dela faz parte do contrato
    ; (quem deixa a janela sair da frente e erro), entao o probe mantem a
    ; janela ativa durante a espera para provar o caminho do timeout e nao
    ; o caminho do foco.
    SetTimer(ManterFocoDaJanela, 500)
    if (AguardarImagem(janela, [imagemSalvou], [0, 0, 399, 99]) != 0)
        throw Error("AguardarImagem deveria retornar 0 no timeout sem correspondencia")
    SetTimer(ManterFocoDaJanela, 0)
    if (A_CoordModePixel != "Screen")
        throw Error("AguardarImagem nao restaurou CoordMode Pixel apos timeout")

    erroCapturado := false
    try ResolverCaminhoImagem([A_Temp "\Praxis\imagem_inexistente.png"])
    catch ErroFatal
        erroCapturado := true
    if !erroCapturado
        throw Error("ResolverCaminhoImagem aceitou caminho ausente")

    FileAppend("OK: imagens`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    CoordMode("Pixel", modoPixelAnterior)
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao("ociosa")
    janelaTeste.Destroy()
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: imagens")
ExitApp()

ManterFocoDaJanela() {
    global janela
    WinActivate(janela)
}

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