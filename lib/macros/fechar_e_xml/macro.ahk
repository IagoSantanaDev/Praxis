; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Macro de fechamento e XML de remessa: para cada remessa informada, fecha a
; remessa no FFCV (quando o checkbox estiver ativo) e gera o XML (quando o
; checkbox estiver ativo). A ordem é por fase: primeiro todas as remessas
; fechadas, depois todos os XMLs. Nenhum passo opcional e nenhuma tela e
; chamada por este arquivo: quem casa janela, coordenada e tecla e a camada de
; telas.

ExecutarMacroFecharEGerarXml(parametros) {
    remessas := ListaDeRemessasFecharEGerarXml(ParametroFecharEGerarXml(parametros, "remessas"))
    fechar := ParametroFecharEGerarXml(parametros, "fechar_remessa") = "true"
    gerar := ParametroFecharEGerarXml(parametros, "gerar_xml") = "true"

    if !fechar && !gerar
        throw ValueError("Marque ao menos um dos checkboxes: Fechar Remessa ou Gerar XML."
            , "ExecutarMacroFecharEGerarXml", parametros)

    dataEntrega := ParametroFecharEGerarXml(parametros, "data_entrega")
    dataVencimento := ParametroFecharEGerarXml(parametros, "data_vencimento")

    if fechar {
        if (Type(dataEntrega) != "String") || (Trim(dataEntrega) = "")
            throw ValueError("A data de entrega é obrigatória quando Fechar Remessa estiver ativo."
                , "ExecutarMacroFecharEGerarXml", dataEntrega)
        if (Type(dataVencimento) != "String") || (Trim(dataVencimento) = "")
            throw ValueError("A data de vencimento é obrigatória quando Fechar Remessa estiver ativo."
                , "ExecutarMacroFecharEGerarXml", dataVencimento)
        if !DataFechamentoValida(dataEntrega)
            throw ValueError("A data de entrega deve vir como dd/mm/aaaa (recebido: "
                DescreverValorRecusado(dataEntrega) ")", "ExecutarMacroFecharEGerarXml", dataEntrega)
        if !DataFechamentoValida(dataVencimento)
            throw ValueError("A data de vencimento deve vir como dd/mm/aaaa (recebido: "
                DescreverValorRecusado(dataVencimento) ")", "ExecutarMacroFecharEGerarXml", dataVencimento)

        for remessa in remessas {
            fechamento := FecharRemessa(remessa, dataEntrega, dataVencimento)
            AdicionarItem(Configuracao.NivelItemInformativo, remessa " | —"
                , TextoDaRemessa(Configuracao.TextoRemessaFechada
                    , ["{entrega}", dataEntrega, "{vencimento}", dataVencimento]))
            AdicionarItensDeImpressao(fechamento["eventos"], remessa " | —")
        }
    }

    if gerar {
        for remessa in remessas {
            caminho := GerarXmlTiss(remessa)
            AdicionarItem(Configuracao.NivelItemInformativo, remessa " | —"
                , TextoDaRemessa(Configuracao.TextoRemessaXmlGerado, ["{caminho}", caminho]))
        }
    }

    return Map("categoria", CategoriaDoLote()
        , "resumo", TextoDaRemessa(Configuracao.TextoFecharEXmlResumoMacro
            , ["{quantidade}", remessas.Length]))
}

ParametroFecharEGerarXml(parametros, id) {
    if !(parametros is Map) || !parametros.Has(id)
        throw ValueError("Parâmetro " id " ausente", "ParametroFecharEGerarXml", id)
    return parametros[id]
}
