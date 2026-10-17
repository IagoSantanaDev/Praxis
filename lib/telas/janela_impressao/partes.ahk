; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Esta tela nunca abre sozinha: quem a abriu no FFCV a mantém aberta e chama o
; fluxo para imprimir. Se ela sumir, a causa é do fluxo que chamou.
GarantirJanelaRelatorio(criterio, titulo) {
    inicio := A_TickCount
    hwnd := 0
    if !Aguardar(() => (hwnd := WinExist(criterio)) != 0, Configuracao.TimeoutTela)
        throw ErroFatal("A tela " titulo " não apareceu em " Configuracao.TimeoutTela " ms.", "GarantirJanelaRelatorio")
    janela := "ahk_id " hwnd
    EsperarTelaPronta(() => WinExist(janela) != 0, janela
        , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: tela " titulo " garantida em " (A_TickCount - inicio) " ms. hwnd=" hwnd ".")
    return janela
}

; Só existe quando o operador deixou uma instância de fundo aberta. Imprimir
; antes de descartá-la mistura o relatório novo com o que já estava na fila.
DescartarRelatoriosDeFundo() {
    if !WinExist(IMPRESSAO_JANELA_FUNDO) {
        Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: nenhum relatorio de fundo para descartar.")
        return true
    }
    Registrar(Configuracao.NivelRegistroEtapa, "Impressao: descartando relatorio de fundo.")
    if !EncerrarProcessoDaJanela(IMPRESSAO_JANELA_FUNDO)
        throw ErroFatal("A instância de fundo dos relatórios (RWRBE60.EXE) não foi encerrada.", "DescartarRelatoriosDeFundo")
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: relatorio de fundo descartado.")
    return true
}

AcionarImpressao(janela) {
    inicio := A_TickCount
    resultado := ClicarBotao(janela, IMPRESSAO_BOTAO_IMPRIMIR)
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: botao Imprimir " (resultado ? "acionado" : "nao acionado") " em " (A_TickCount - inicio) " ms.")
    return resultado
}

ConfirmarAcionamentoImpressao(cliqueConfirmado, andamentoApareceu, titulo) {
    if !cliqueConfirmado && !andamentoApareceu
        throw ErroFatal("Não consegui acionar Imprimir na tela " titulo ".", "AcionarImpressao")
    return andamentoApareceu
}

EsperarJanelaAndamento(timeoutMs) {
    inicio := A_TickCount
    hwnd := 0
    Aguardar(() => (hwnd := WinExist(IMPRESSAO_JANELA_ANDAMENTO)) != 0, timeoutMs)
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: espera da janela de andamento concluida em " (A_TickCount - inicio) " ms. hwnd=" hwnd ".")
    return hwnd
}

AvisarAndamentoAusente(timeoutMs) {
    texto := StrReplace(Configuracao.TextoImpressaoAndamentoNaoApareceu
        , "{timeout}", timeoutMs / 1000)
    Registrar(Configuracao.NivelRegistroAviso, texto)
    AdicionarItem(Configuracao.NivelItemAviso, IMPRESSAO_ROTULO_ITEM, texto)
}

; O campo só é reescrito quando o macro pediu outro valor. O foco vai até ele
; por Shift+Tab e o texto entra pelo Edit1 da tela; quem escreve confirma a
; gravação pelo mesmo texto lido de volta.
DefinirQuantidadeCopias(janela, quantidadeCopias) {
    inicio := A_TickCount
    if CopiasJaPreenchidas(quantidadeCopias) {
        Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: quantidade de copias ja preenchida (" IMPRESSAO_COPIAS_NA_TELA ").")
        return true
    }
    if !EnviarAtalho(janela, "+{Tab}")
        throw ErroFatal("Não consegui trazer a tela " IMPRESSAO_TITULO_ENVIO " para frente antes de alcançar Quant. Cópias.", "DefinirQuantidadeCopias")
    if !EscreverTexto(janela, IMPRESSAO_CAMPO_COPIAS, quantidadeCopias)
        throw ErroFatal("Não consegui escrever " quantidadeCopias " em Quant. Cópias na tela "
            IMPRESSAO_TITULO_ENVIO ".", "DefinirQuantidadeCopias")
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: quantidade de copias definida para " quantidadeCopias " em " (A_TickCount - inicio) " ms.")
    return true
}
