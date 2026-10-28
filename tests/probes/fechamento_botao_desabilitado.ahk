#Requires AutoHotkey v2.0
#SingleInstance Force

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

probe_marcador := A_Temp "\Praxis\fechamento_botao_desabilitado-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
falhou := false
cliques := 0
MV_MODAL_FECHAMENTO := "Janela de popup inexistente no probe"
IMPRESSAO_JANELA_RELATORIO := "Relatorio inexistente no probe"
pastaImagemProbe := A_ScriptDir "\ImageSearch"
imagemProbe := pastaImagemProbe "\log_erro.png"
DirCreate(pastaImagemProbe)
FileCopy(A_ScriptDir "\..\..\assets\fechar_remessa\log_erro.png", imagemProbe, 1)
tela := Gui("+ToolWindow", "Praxis Probe Atendimentos Desabilitado")

try {
    tela.AddButton(, "Outro")
    atendimentos := tela.AddButton(, FECHAMENTO_ROTULO_ATENDIMENTOS)
    atendimentos.Enabled := false
    tela.AddButton(, "Button3 habilitado")
    atendimentos.OnEvent("Click", RegistrarCliqueProbe)
    tela.Show("w400 h200")
    janela := "ahk_id " tela.Hwnd

    if !ControlGetEnabled(FECHAMENTO_BOTAO_ATENDIMENTOS, janela)
        throw Error("O fixture nao deixou Button3 habilitado")
    if (EstadoBotaoAtendimentos(janela) != "desabilitado")
        throw Error("EstadoBotaoAtendimentos ignorou o estado do botao pelo rotulo")
    if EstadoBotaoPorTexto(janela, FECHAMENTO_ROTULO_ATENDIMENTOS) != "desabilitado"
        throw Error("EstadoBotaoPorTexto nao reconheceu o botao desabilitado")
    if ClicarBotaoPorTexto(janela, FECHAMENTO_ROTULO_ATENDIMENTOS)
        throw Error("ClicarBotaoPorTexto aceitou o botao desabilitado")
    if (cliques != 0)
        throw Error("ClicarBotaoPorTexto acionou o botao desabilitado")
    desabilitadoFatal := false
    try {
        AbrirAtendimentos(janela)
    } catch ErroFatal as erro {
        desabilitadoFatal := erro.What = "AbrirAtendimentos"
    }
    if !desabilitadoFatal
        throw Error("Popup de informação com Atendimentos desabilitado nao foi recusado")
    if (cliques != 0)
        throw Error("AbrirAtendimentos acionou Click no botao desabilitado")

    FileAppend("OK: fechamento_botao_desabilitado`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    RegistrarFalhaProbe(erro)
} finally {
    tela.Destroy()
    if DirExist(pastaImagemProbe)
        DirDelete(pastaImagemProbe, true)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(falhou ? 1 : 0)

MsgBox(falhou ? "FAIL: fechamento_botao_desabilitado" : "OK: fechamento_botao_desabilitado")
ExitApp(falhou ? 1 : 0)

RegistrarCliqueProbe(*) {
    global cliques
    cliques += 1
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: fechamento_botao_desabilitado`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

; Dublê: `FecharRemessaNaTela` imprime o relatório de atendimentos, e este
; probe não exercita o fechamento completo.
ImprimirRelatorioAtendimentos() {
    throw Error("ImprimirRelatorioAtendimentos nao exercitado neste probe", "ImprimirRelatorioAtendimentos")
}

ConsultarEImprimirRelatorioDaRemessa(remessa) {
    throw Error("ConsultarEImprimirRelatorioDaRemessa nao exercitado neste probe"
        , "ConsultarEImprimirRelatorioDaRemessa")
}
