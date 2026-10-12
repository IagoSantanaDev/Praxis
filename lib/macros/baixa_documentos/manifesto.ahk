; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ManifestoMacroBaixaDocumentos() {
    return Map(
        "id", "baixa_documentos",
        "nome", "Baixa de documentos",
        "categoria", "Baixa de documentos",
        "descricao", "Marca como Recebidas as contas pendentes dos protocolos informados no MOV DOC. Não cria remessa no FFCV.",
        "entrada", ExecutarMacroBaixaDocumentos,
        "parametros", [
            Map(
                "id", "protocolos",
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Protocolos",
                "obrigatorio", true
            )
        ]
    )
}
