; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Macro de fechamento e XML de remessa: para cada remessa informada, fecha a
; remessa no FFCV (quando o checkbox estiver ativo) e gera o XML (quando o
; checkbox estiver ativo). A ordem é por fase: primeiro todas as remessas
; fechadas, depois todos os XMLs. Nenhum passo opcional e nenhuma tela e
; chamada por este arquivo: quem casa janela, coordenada e tecla e a camada de
; telas.

ExecutarMacroFecharEGerarXml(parametros) {
    remessas := ListaDeRemessas(ParametroFecharEGerarXml(parametros, "remessas"))
    fechar := ParametroFecharEGerarXml(parametros, "fechar_remessa") = "true"
    gerar := ParametroFecharEGerarXml(parametros, "gerar_xml") = "true"

    if !fechar && !gerar
        throw ValueError("Marque ao menos um dos checkboxes: Fechar Remessa ou Gerar XML."
            , "ExecutarMacroFecharEGerarXml", parametros)

    dataEntrega := ParametroFecharEGerarXml(parametros, "data_entrega")
    dataVencimento := ParametroFecharEGerarXml(parametros, "data_vencimento")

    inicio := A_TickCount
    RegistrarInicioFluxo("Fechar e XML", "remessas=" remessas.Length ", fechar=" fechar ", gerar=" gerar)

    try {
        if fechar {
            if (Type(dataEntrega) != "String") || (Trim(dataEntrega) = "")
                throw ValueError("A data de entrega é obrigatória quando Fechar Remessa estiver ativo."
                    , "ExecutarMacroFecharEGerarXml", dataEntrega)
            if (Type(dataVencimento) != "String") || (Trim(dataVencimento) = "")
                throw ValueError("A data de vencimento é obrigatória quando Fechar Remessa estiver ativo."
                    , "ExecutarMacroFecharEGerarXml", dataVencimento)
            datas := ValidarDatasDoMacro(dataEntrega, dataVencimento)
            dataEntrega := datas["entrega"]
            dataVencimento := datas["vencimento"]

            for remessa in remessas {
                Registrar(Configuracao.NivelRegistroEtapa, "Fechar e XML: fechando remessa " remessa ".")
                fechamento := FecharRemessa(remessa, dataEntrega, dataVencimento)
                jaEstavaFechada := AdicionarAvisoRemessaJaFechada(fechamento["eventos"], remessa)
                if !jaEstavaFechada
                    AdicionarItem(Configuracao.NivelItemInformativo, remessa
                        , TextoDaRemessa(Configuracao.TextoRemessaFechada
                            , ["{entrega}", dataEntrega, "{vencimento}", dataVencimento]))
                AdicionarItensDeImpressao(fechamento["eventos"], remessa)
                Registrar(Configuracao.NivelRegistroDetalhe, "Fechar e XML: remessa " remessa " concluida.")
            }
        }

        if gerar {
            for remessa in remessas {
                Registrar(Configuracao.NivelRegistroEtapa, "Fechar e XML: gerando XML da remessa " remessa ".")
                caminho := GerarXmlTiss(remessa)
                AdicionarResultadoXmlTiss(remessa, remessa, caminho)
                Registrar(Configuracao.NivelRegistroDetalhe, "Fechar e XML: XML da remessa " remessa " concluido.")
            }
        }

        resultadoMacro := Map("categoria", CategoriaDoLote()
            , "resumo", TextoDaRemessa(Configuracao.TextoFecharEXmlResumoMacro
                , ["{quantidade}", remessas.Length]))
        RegistrarFimFluxo("Fechar e XML", (A_TickCount - inicio) & 0xFFFFFFFF
            , "remessas=" remessas.Length)
        return resultadoMacro
    } catch {
        ConverterFatosDoDiarioFecharEXml()
        Registrar(Configuracao.NivelRegistroErro, "Fechar e XML: falha durante a execucao.")
        throw
    }
}

ConverterFatosDoDiarioFecharEXml() {
    for fato in FatosDoDiario() {
        tipo := fato["tipo"]
        remessa := (fato.Has("remessa") && fato["remessa"] != "") ? fato["remessa"] : "—"
        switch tipo {
            case "remessa_criada":
                AdicionarItem(Configuracao.NivelItemInformativo, remessa, "Remessa criada.")
            case "conta_inserida":
                quantidade := fato.Has("quantidade") ? fato["quantidade"] : 0
                AdicionarItem(Configuracao.NivelItemInformativo, remessa
                    , quantidade " conta(s) inserida(s) até a falha.")
            case "remessa_salva":
                AdicionarItem(Configuracao.NivelItemInformativo, remessa, "Remessa salva.")
            case "contas_desvinculadas":
                quantidade := fato.Has("quantidade") ? fato["quantidade"] : 0
                AdicionarItem(Configuracao.NivelItemInformativo, remessa
                    , quantidade " conta(s) desvinculada(s).")
            case "remessa_excluida":
                AdicionarItem(Configuracao.NivelItemInformativo, remessa, "Remessa excluída.")
            case "protocolo_salvo":
                protocolo := (fato.Has("protocolo") && fato["protocolo"] != "") ? fato["protocolo"] : "—"
                AdicionarItem(Configuracao.NivelItemInformativo, protocolo, "Protocolo salvo.")
            case "baixa_salva":
                protocolo := (fato.Has("protocolo") && fato["protocolo"] != "") ? fato["protocolo"] : "—"
                AdicionarItem(Configuracao.NivelItemInformativo, protocolo, "Baixa salva.")
            case "tiss_log_erro":
                caminho := (fato.Has("caminho") && fato["caminho"] != "") ? fato["caminho"] : "—"
                temRegerar := false
                for outroFato in FatosDoDiario() {
                    if (outroFato["tipo"] = "tiss_regerar_lotes"
                        && outroFato.Has("remessa") && outroFato["remessa"] = remessa)
                        temRegerar := true
                }
                if temRegerar
                    AdicionarItem(Configuracao.NivelItemExigeAcao, remessa
                        , TextoDaRemessa(Configuracao.TextoRemessaXmlErroMvRegerado, ["{caminho}", caminho]))
                else
                    AdicionarItem(Configuracao.NivelItemExigeAcao, remessa
                        , TextoDaRemessa(Configuracao.TextoRemessaXmlErroMv, ["{caminho}", caminho]))
            case "tiss_regerar_lotes":
                caminho := (fato.Has("caminho") && fato["caminho"] != "") ? fato["caminho"] : "—"
                temErro := false
                for outroFato in FatosDoDiario() {
                    if (outroFato["tipo"] = "tiss_log_erro"
                        && outroFato.Has("remessa") && outroFato["remessa"] = remessa)
                        temErro := true
                }
                if temErro
                    continue
                AdicionarItem(Configuracao.NivelItemAviso, remessa
                    , TextoDaRemessa(Configuracao.TextoRemessaXmlRegerado, ["{caminho}", caminho]))
            default:
                continue
        }
    }
}

ParametroFecharEGerarXml(parametros, id) {
    if !(parametros is Map) || !parametros.Has(id)
        throw ValueError("Parâmetro " id " ausente", "ParametroFecharEGerarXml", id)
    return parametros[id]
}
