; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ManifestoMacroBaixaDocumentos() {
    return Map(
        "id", "baixa_documentos",
        "nome", "Baixa de documentos",
        "categoria", "Movimentação",
        "descricao", "Marca como Recebidas as contas pendentes dos protocolos informados no MOV DOC.",
        "entrada", ExecutarMacroBaixaDocumentos,
        "registro", Map(
            "principal", "Protocolo"
        ),
        "parametros", [
            ParametroListaNumericaManifesto(
                "protocolos", "Protocolos", Configuracao.DigitosProtocoloMin, "protocolo")
        ]
    )
}
