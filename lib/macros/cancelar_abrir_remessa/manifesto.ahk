; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

ManifestoMacroCancelarEAbrirRemessa() {
    return Map(
        "id", "cancelar_abrir_remessa",
        "nome", "Cancelar & Abrir Remessa",
        "categoria", "Faturamento",
        "descricao", "Consulta remessas no TISS, cancela o XML opcionalmente e abre as remessas selecionadas no FFCV.",
        "entrada", ExecutarMacroCancelarEAbrirRemessa,
        "registro", Map(
            "principal", "Remessa"
        ),
        "exige_ao_menos_um", ["cancelar_xml", "abrir_remessa"],
        "parametros", [
            ParametroListaNumericaManifesto(
                "remessas", "Remessas", Configuracao.DigitosRemessaMin, "remessa"),
            Map(
                "id", "cancelar_xml",
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Cancelar XML",
                "obrigatorio", false,
                "padrao", 1
            ),
            Map(
                "id", "abrir_remessa",
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Abrir Remessa",
                "obrigatorio", false,
                "padrao", 1
            )
        ]
    )
}
