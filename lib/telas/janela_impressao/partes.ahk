; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Esta tela nunca abre sozinha: quem a abriu no FFCV a mantém aberta e chama o
; fluxo para imprimir. Se ela sumir, a causa é do fluxo que chamou.
GarantirJanelaRelatorio(criterio, titulo) {
    inicio := A_TickCount
    hwnd := 0
    if !Aguardar(() => (hwnd := WinExist(criterio)) != 0, Configuracao.TimeoutTelaMs)
        throw ErroFatal("A tela " titulo " não apareceu em " Configuracao.TimeoutTelaMs " ms.", "GarantirJanelaRelatorio")
    janela := "ahk_id " hwnd
    EsperarTelaPronta(() => WinExist(janela) != 0, janela
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: tela " titulo " garantida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms. hwnd=" hwnd ".")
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
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: botao Imprimir " (resultado ? "acionado" : "nao acionado") " em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return resultado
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
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: quantidade de copias definida para " quantidadeCopias " em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

; Os passos de imprimir sao os mesmos em qualquer relatorio: descartar o
; que estava em segundo plano, acionar Imprimir e esperar a tela de
; andamento sumir. O que muda entre os relatorios e o campo do valor a
; escrever, e isso fica na entrada de cada um.
ImprimirRelatorioAberto(janela, titulo) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Impressao: iniciando impressao do relatorio " titulo ".")
    DescartarRelatoriosDeFundo()
    cliqueConfirmado := AcionarImpressao(janela)
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: acionamento de Imprimir em " titulo ": " (cliqueConfirmado ? "confirmado" : "nao confirmado") ".")

    hwndAndamento := EsperarJanelaAndamento(Configuracao.TimeoutTelaMs)
    andamentoApareceu := hwndAndamento != 0
    impressaoConfirmada := ConfirmarAcionamentoImpressao(
        cliqueConfirmado, andamentoApareceu, titulo)
    eventos := []
    if !impressaoConfirmada {
        RegistrarEvento(eventos, "Impressao", "impressao_andamento_ausente", Map(
            "relatorio", titulo,
            "timeoutSegundos", Configuracao.TimeoutTelaMs / 1000))
        return Map("confirmada", false, "eventos", eventos)
    }

    ; Sem prazo total, de proposito: a impressao pode levar minutos e o botao
    ; Parar e a unica saida alternativa (decisao 1.24).
    Registrar(Configuracao.NivelRegistroEtapa, "Impressao: aguardando o fim da impressao (sem prazo; Parar e a saida).")
    inicioAndamento := A_TickCount
    AguardarAusenciaEstavel(
        () => WinExist(IMPRESSAO_JANELA_ANDAMENTO),
        Configuracao.AusenciaEstavelMs)
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: tela de andamento sumiu apos "
        ((A_TickCount - inicioAndamento) & 0xFFFFFFFF) " ms; relatorio " titulo " levou "
        ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return Map("confirmada", true, "eventos", eventos)
}
