#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\telas\janela_impressao\constantes.ahk
#Include ..\..\lib\telas\imprimir_relatorio\constantes.ahk
#Include ..\..\lib\telas\imprimir_relatorio\partes.ahk
#Include ..\..\lib\telas\imprimir_relatorio\fluxo.ahk

probe_marcador := A_Temp "\Praxis\imprimir_relatorio_fluxo-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

probe_ordem := []
probe_resultados := [
    Map("confirmada", false, "eventos", [Map("tipo", "impressao_andamento_ausente")]),
    Map("confirmada", true, "eventos", [])
]
probe_gui := Gui("+ToolWindow", "MV2000i - Faturamento - [Consulta: Faturas e Remessas - HOSPITAL SAO RAFAEL]")
probe_gui.Show("w500 h300")
probe_janela := "ahk_id " probe_gui.Hwnd

try {
    entradaInvalidaRecusada := false
    try {
        ConsultarEImprimirRelatorioDaRemessa("12345")
    } catch ValueError as erro {
        entradaInvalidaRecusada := true
        if (erro.What != "ConsultarEImprimirRelatorioDaRemessa")
            throw Error("Remessa curta recusada pela camada errada: " erro.What)
    }
    if !entradaInvalidaRecusada || probe_ordem.Length
        throw Error("Remessa inválida tocou no FFCV")

    resultadoNaoConfirmado := ConsultarEImprimirRelatorioDaRemessa("123456")
    resultadoConfirmado := ConsultarEImprimirRelatorioDaRemessa("654321")
    if resultadoNaoConfirmado["confirmada"] || !resultadoConfirmado["confirmada"]
        throw Error("O fluxo não preservou o resultado da impressão")
    if (probe_ordem.Length != 30)
        throw Error("Quantidade inesperada de ações: " probe_ordem.Length)

    esperado := [
        "inicio:Imprimir Relatório da Remessa",
        "modulo:FFCV",
        "assinatura",
        "atalho:" IMPRIMIR_RELATORIO_ATALHO_CONSULTA,
        "espera:" IMPRIMIR_RELATORIO_TITULO_CONSULTA,
        "imagem:mv:consulta_habilitada",
        "texto:Edit27=123456",
        "clique:" IMPRIMIR_RELATORIO_BOTAO_CONSULTA,
        "imagem:mv:consulta",
        "clique:" IMPRIMIR_RELATORIO_BOTAO_RELATORIO,
        "imprimir",
        "espera_fora:" IMPRESSAO_JANELA_RELATORIO,
        "espera:" IMPRIMIR_RELATORIO_TITULO_CONSULTA,
        "saida:" IMPRIMIR_RELATORIO_BOTAO_SAIR,
        "fim:Imprimir Relatório da Remessa",
        "inicio:Imprimir Relatório da Remessa",
        "modulo:FFCV",
        "assinatura",
        "atalho:" IMPRIMIR_RELATORIO_ATALHO_CONSULTA,
        "espera:" IMPRIMIR_RELATORIO_TITULO_CONSULTA,
        "imagem:mv:consulta_habilitada",
        "texto:Edit27=654321",
        "clique:" IMPRIMIR_RELATORIO_BOTAO_CONSULTA,
        "imagem:mv:consulta",
        "clique:" IMPRIMIR_RELATORIO_BOTAO_RELATORIO,
        "imprimir",
        "espera_fora:" IMPRESSAO_JANELA_RELATORIO,
        "espera:" IMPRIMIR_RELATORIO_TITULO_CONSULTA,
        "saida:" IMPRIMIR_RELATORIO_BOTAO_SAIR,
        "fim:Imprimir Relatório da Remessa"
    ]
    for indice, item in esperado {
        if (probe_ordem[indice] != item)
            throw Error("Ordem divergente no passo " indice ": "
                probe_ordem[indice] " != " item)
    }
    FileAppend("OK: imprimir_relatorio_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

probe_gui.Destroy()
if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: imprimir_relatorio_fluxo")
ExitApp()

GarantirModulo(criterio, nome, estavelMs, timeoutMs) {
    global probe_ordem, probe_janela
    probe_ordem.Push("modulo:" nome)
    return probe_janela
}

AssinaturaTela(janela, campos) {
    global probe_ordem
    probe_ordem.Push("assinatura")
    return Map("hwnd", 1, "classe", "ui60MDIroot_W32", "titulo", "FFCV", "controles", 3)
}

RegistrarInicioFluxo(nome, dados) {
    global probe_ordem
    probe_ordem.Push("inicio:" nome)
}

RegistrarFimFluxo(nome, decorrido, dados) {
    global probe_ordem
    probe_ordem.Push("fim:" nome)
}

Registrar(nivel, texto) {
}

EnviarAtalho(janela, atalho) {
    global probe_ordem
    probe_ordem.Push("atalho:" atalho)
    return true
}

EsperarTelaPronta(chegou, janela, estavelMs, timeoutMs) {
    global probe_ordem
    if !chegou()
        throw Error("A espera não reconheceu a tela de consulta no título variável")
    probe_ordem.Push("espera:" IMPRIMIR_RELATORIO_TITULO_CONSULTA)
}

EsperarTelaVoltar(janela, criterioDeFora, chegou, estavelMs, timeoutMs) {
    global probe_ordem
    if (criterioDeFora != IMPRESSAO_JANELA_RELATORIO)
        throw Error("A espera não usou a janela do relatório como critério de fora")
    probe_ordem.Push("espera_fora:" criterioDeFora)
    EsperarTelaPronta(chegou, janela, estavelMs, timeoutMs)
}

CaminhoImagemMv(nome) {
    return "mv:" nome
}

AguardarImagem(janela, caminhos, timeoutMs) {
    global probe_ordem
    probe_ordem.Push("imagem:" caminhos[1])
    return true
}

EscreverTexto(janela, classNN, texto) {
    global probe_ordem
    probe_ordem.Push("texto:" classNN "=" texto)
    return true
}

ClicarEConferir(janela, acionar, caminhos, timeoutMs) {
    acionar()
    return AguardarImagem(janela, caminhos, timeoutMs)
}

ClicarBotao(janela, classNN) {
    global probe_ordem
    probe_ordem.Push("clique:" classNN)
    return true
}

ImprimirRelatorioAtendimentos() {
    global probe_ordem, probe_resultados
    probe_ordem.Push("imprimir")
    return probe_resultados.RemoveAt(1)
}

FecharTelaDoMv(janela, botao, assinatura, titulo, nomeFuncao) {
    global probe_ordem
    probe_ordem.Push("saida:" botao)
    if (titulo != IMPRIMIR_RELATORIO_TITULO_CONSULTA
        || nomeFuncao != "ConsultarEImprimirRelatorioDaRemessa")
        throw Error("O fechamento perdeu contrato da tela")
    return true
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador, probe_gui
    try probe_gui.Destroy()
    catch {
    }
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: imprimir_relatorio_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
