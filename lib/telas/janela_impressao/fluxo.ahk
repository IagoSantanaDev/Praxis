; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Devolve Map {confirmada, eventos}. `confirmada` e verdadeiro quando a
; impressão foi confirmada (a janela de andamento apareceu e fechou); o que
; aconteceu e o operador precisa ver volta como evento, e quem decide o texto
; que ele le e o macro que chamou.
ImprimirRelatorioAtendimentos() {
    inicio := A_TickCount
    RegistrarInicioFluxo("Impressao de Relatorio de Atendimentos", "")
    janela := GarantirJanelaRelatorio(IMPRESSAO_JANELA_RELATORIO, IMPRESSAO_TITULO_RELATORIO)
    resultado := ImprimirRelatorioAberto(janela, IMPRESSAO_TITULO_RELATORIO)
    imprimir := resultado["confirmada"]
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: relatorio de atendimentos concluido em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms. confirmado=" (imprimir ? "sim" : "nao") ".")
    RegistrarFimFluxo("Impressao de Relatorio de Atendimentos", ((A_TickCount - inicio) & 0xFFFFFFFF), "confirmado=" (imprimir ? "sim" : "nao"))
    return resultado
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
    AguardarAusenciaEstavel(
        () => WinExist(IMPRESSAO_JANELA_ANDAMENTO),
        Configuracao.AusenciaEstavelMs)
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: relatorio " titulo " concluido em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return Map("confirmada", true, "eventos", eventos)
}

; A tela de registro de envio tem um campo a mais: Quant. Cópias. O valor é do
; macro que chama, porque o mesmo relatório pode sair com uma ou com várias
; cópias; vazio e o valor que já vem na tela não mudam nada.
ImprimirRelatorioEnvio(quantidadeCopias := "") {
    inicio := A_TickCount
    RegistrarInicioFluxo("Impressao de Relatorio de Registro de Envio", "copias=" (quantidadeCopias = "" ? "<vazio>" : quantidadeCopias))
    ValidarQuantidadeCopias(quantidadeCopias)
    janela := GarantirJanelaRelatorio(IMPRESSAO_JANELA_ENVIO, IMPRESSAO_TITULO_ENVIO)
    DefinirQuantidadeCopias(janela, quantidadeCopias)
    resultado := ImprimirRelatorioAberto(janela, IMPRESSAO_TITULO_ENVIO)
    imprimir := resultado["confirmada"]
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: relatorio de registro de envio concluido em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    RegistrarFimFluxo("Impressao de Relatorio de Registro de Envio", ((A_TickCount - inicio) & 0xFFFFFFFF), "confirmado=" (imprimir ? "sim" : "nao"))
    return resultado
}
