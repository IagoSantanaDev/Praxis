; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Devolve verdadeiro quando a impressão foi confirmada (a janela de andamento
; apareceu e fechou) e falso quando nada pôde ser confirmado,
; o que já virou item de aviso.
ImprimirRelatorioAtendimentos() {
    janela := GarantirJanelaRelatorio(IMPRESSAO_JANELA_RELATORIO, IMPRESSAO_TITULO_RELATORIO)
    return ImprimirRelatorioAberto(janela, IMPRESSAO_TITULO_RELATORIO)
}

; Os passos de imprimir sao os mesmos em qualquer relatorio: descartar o
; que estava em segundo plano, acionar Imprimir e esperar a tela de
; andamento sumir. O que muda entre os relatorios e o campo do valor a
; escrever, e isso fica na entrada de cada um.
ImprimirRelatorioAberto(janela, titulo) {
    DescartarRelatoriosDeFundo()
    cliqueConfirmado := AcionarImpressao(janela)

    hwndAndamento := EsperarJanelaAndamento(Configuracao.TimeoutTela)
    andamentoApareceu := hwndAndamento != 0
    impressaoConfirmada := ConfirmarAcionamentoImpressao(
        cliqueConfirmado, andamentoApareceu, titulo)
    if !impressaoConfirmada {
        AvisarAndamentoAusente(Configuracao.TimeoutTela)
        return false
    }

    AguardarJanelaAndamentoFechar(
        IMPRESSAO_JANELA_ANDAMENTO,
        IMPRESSAO_AUSENCIA_ANDAMENTO_ESTAVEL_MS)
    return true
}

; A tela de registro de envio tem um campo a mais: Quant. Cópias. O valor é do
; macro que chama, porque o mesmo relatório pode sair com uma ou com várias
; cópias; vazio e o valor que já vem na tela não mudam nada.
ImprimirRelatorioEnvio(quantidadeCopias := "") {
    ValidarQuantidadeCopias(quantidadeCopias)
    janela := GarantirJanelaRelatorio(IMPRESSAO_JANELA_ENVIO, IMPRESSAO_TITULO_ENVIO)
    DefinirQuantidadeCopias(janela, quantidadeCopias)
    return ImprimirRelatorioAberto(janela, IMPRESSAO_TITULO_ENVIO)
}
