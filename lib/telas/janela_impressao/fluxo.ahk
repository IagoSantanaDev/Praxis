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
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressao: relatorio de registro de envio concluido em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms. confirmado=" (imprimir ? "sim" : "nao") ".")
    RegistrarFimFluxo("Impressao de Relatorio de Registro de Envio", ((A_TickCount - inicio) & 0xFFFFFFFF), "confirmado=" (imprimir ? "sim" : "nao"))
    return resultado
}
