; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Esta tela nunca abre sozinha: quem a abriu no FFCV a mantém aberta e chama o
; fluxo para imprimir. Se ela sumir, a causa é do fluxo que chamou.
GarantirJanelaRelatorio() {
    hwnd := WinExist(IMPRESSAO_JANELA_RELATORIO)
    if !hwnd
        throw ErroFatal("A tela " IMPRESSAO_TITULO_RELATORIO " não está aberta. O fluxo que abre o relatório deve imprimi-lo antes de sair.", "GarantirJanelaRelatorio")
    janela := "ahk_id " hwnd
    if !TrazerAFrente(janela, Configuracao.TimeoutTela)
        throw ErroFatal("Não consegui trazer a tela " IMPRESSAO_TITULO_RELATORIO " para frente.", "GarantirJanelaRelatorio")
    if !AguardarTelaEstavel(janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
        throw ErroFatal("A tela " IMPRESSAO_TITULO_RELATORIO " não estabilizou.", "GarantirJanelaRelatorio")
    return janela
}

; Só existe quando o operador deixou uma instância de fundo aberta. Imprimir
; antes de descartá-la mistura o relatório novo com o que já estava na fila.
DescartarRelatoriosDeFundo() {
    if !WinExist(IMPRESSAO_JANELA_FUNDO)
        return true
    if !EncerrarProcessoDaJanela(IMPRESSAO_JANELA_FUNDO)
        throw ErroFatal("A instância de fundo dos relatórios (RWRBE60.EXE) não foi encerrada.", "DescartarRelatoriosDeFundo")
    return true
}

AcionarImpressao(janela) {
    if !ClicarBotao(janela, IMPRESSAO_BOTAO_IMPRIMIR)
        throw ErroFatal("Não consegui acionar Imprimir na tela " IMPRESSAO_TITULO_RELATORIO ".", "AcionarImpressao")
}

EsperarJanelaAndamento(timeoutMs) {
    hwnd := 0
    Aguardar(() => (hwnd := WinExist(IMPRESSAO_JANELA_ANDAMENTO)) != 0, timeoutMs)
    return hwnd
}

; Sem prazo: enquanto a tela existir, a impressão está em andamento. O Parar e
; a única saída se ela nunca fechar.
AguardarFechamentoAndamento() {
    while WinExist(IMPRESSAO_JANELA_ANDAMENTO) {
        VerificarParada()
        Sleep(Configuracao.PollEspera)
    }
    return true
}

AvisarAndamentoAusente(timeoutMs) {
    texto := StrReplace(Configuracao.TextoImpressaoAndamentoNaoApareceu
        , "{timeout}", timeoutMs / 1000)
    Registrar(Configuracao.NivelRegistroAviso, texto)
    AdicionarItem(Configuracao.NivelItemAviso, IMPRESSAO_ROTULO_ITEM, texto)
}