; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ValidarListaProtocolosBaixa(texto) {
    if (Type(texto) != "String" || Trim(texto) = "")
        throw ValueError("Informe ao menos um protocolo", "ValidarListaProtocolosBaixa", texto)

    protocolos := []
    vistos := Map()
    for bruto in StrSplit(texto, ",") {
        protocolo := Trim(bruto)
        if (protocolo = "")
            continue
        if !ProtocoloBaixaValido(protocolo)
            throw ValueError("Protocolo deve conter somente digitos e no minimo " Configuracao.BaixaDigitosProtocoloMin " caracteres", "ValidarListaProtocolosBaixa", protocolo)
        if vistos.Has(protocolo)
            throw ValueError("A lista contem protocolo duplicado", "ValidarListaProtocolosBaixa", protocolo)
        vistos[protocolo] := true
        protocolos.Push(protocolo)
    }
    if (protocolos.Length = 0)
        throw ValueError("Informe ao menos um protocolo", "ValidarListaProtocolosBaixa", texto)
    return protocolos
}

ExecutarMacroBaixaDocumentos(parametros) {
    if !(parametros is Map) || !parametros.Has("protocolos")
        throw ValueError("Parametro protocolos ausente", "ExecutarMacroBaixaDocumentos")
    protocolos := ValidarListaProtocolosBaixa(parametros["protocolos"])

    processados := 0
    for protocolo in protocolos {
        BaixarProtocolo(protocolo, false)
        processados += 1
    }
    return FormarResultadoMacroBaixa(processados)
}

FormarResultadoMacroBaixa(processados) {
    categoria := Configuracao.CategoriaOk
    for item in ItensAcumulados() {
        if (item["nivel"] = Configuracao.NivelItemAviso
            || item["nivel"] = Configuracao.NivelItemExigeAcao) {
            categoria := Configuracao.CategoriaOkComAvisos
            break
        }
    }
    resumo := StrReplace(Configuracao.TextoBaixaResumoMacro, "{quantidade}", processados)
    return Map("categoria", categoria, "resumo", resumo)
}
