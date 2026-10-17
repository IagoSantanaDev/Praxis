ParametroListaNumericaManifesto(id, rotulo, minimo, unidade) {
    return Map(
        "id", id,
        "tipo", Configuracao.TipoParametroNumeros,
        "rotulo", rotulo,
        "dica", "Mínimo " minimo " dígitos por " unidade "; separe por vírgula.",
        "obrigatorio", true
    )
}

ParametroDataCondicionalManifesto(id, rotulo, relacao, dependencia) {
    if (Type(relacao) != "String")
        throw ValueError("A relação condicional da data deve ser texto"
            , "ParametroDataCondicionalManifesto", relacao)

    parametro := Map(
        "id", id,
        "mesma_linha", true,
        "tipo", Configuracao.TipoParametroData,
        "rotulo", rotulo,
        "dica", "dd/mm/aaaa.",
        "obrigatorio", false
    )

    if (relacao = "exige_quando") {
        if !(dependencia is Array) || !dependencia.Length
            throw ValueError("exige_quando da data deve ser lista de ids"
                , "ParametroDataCondicionalManifesto", dependencia)
        for idDependente in dependencia {
            if (Type(idDependente) != "String" || Trim(idDependente) = "")
                throw ValueError("exige_quando da data aceita somente ids textuais nao vazios"
                    , "ParametroDataCondicionalManifesto", dependencia)
        }
        parametro["exige_quando"] := dependencia
    } else if (relacao = "so_quando_marcado") {
        if (Type(dependencia) != "String" || Trim(dependencia) = "")
            throw ValueError("so_quando_marcado da data deve ser id textual nao vazio"
                , "ParametroDataCondicionalManifesto", dependencia)
        parametro["so_quando_marcado"] := dependencia
    } else {
        throw ValueError("Relação condicional de data não suportada: " relacao
            , "ParametroDataCondicionalManifesto", relacao)
    }

    return parametro
}
