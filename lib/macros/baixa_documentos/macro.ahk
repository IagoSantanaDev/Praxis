; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Macro de baixa de documentos: marca como Recebidas as contas pendentes dos
; protocolos informados no MOV DOC. A regra da lista de protocolos é a
; compartilhada, `ListaDeProtocolos`, que vive com os demais formatos em
; base/execucao/identificadores.ahk.

ExecutarMacroBaixaDocumentos(parametros) {
    if !(parametros is Map) || !parametros.Has("protocolos")
        throw ValueError("Parametro protocolos ausente", "ExecutarMacroBaixaDocumentos")
    protocolos := ListaDeProtocolos(parametros["protocolos"])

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
