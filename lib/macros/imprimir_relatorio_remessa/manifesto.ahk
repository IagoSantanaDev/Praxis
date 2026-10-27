; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

ManifestoMacroImprimirRelatorioRemessa() {
    return Map(
        "id", "imprimir_relatorio_remessa",
        "nome", "Imprimir Relatório de Remessa",
        "categoria", "Faturamento",
        "descricao", "Consulta remessas no FFCV e imprime os relatórios de atendimentos.",
        "entrada", ExecutarMacroImprimirRelatorioRemessa,
        "registro", Map(
            "principal", "Remessa"
        ),
        "parametros", [
            ParametroListaNumericaManifesto(
                "remessas", "Remessas", Configuracao.DigitosRemessaMin, "remessa")
        ]
    )
}
