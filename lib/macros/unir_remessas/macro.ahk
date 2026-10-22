; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Macro de unir remessas: le as remessas informadas no relatorio do FFCV,
; desvincula as contas de cada uma, monta uma remessa so com todas elas e,
; com data de entrega, fecha essa remessa e gera o XML.
;
; Nenhum passo opcional e nenhuma tela e chamada por este arquivo: quem casa
; janela, coordenada e tecla e a camada de telas.
;
; Ordem: relatorio pessoal, desvinculacao de todas as remessas, uma
; insercao so, fechamento e XML da remessa de destino quando ela esta limpa.

ExecutarMacroUnirRemessas(parametros) {
    ConfirmarTiposConhecidosPelaTelaUnir()

    usarArquivo := (parametros.Has("usar_arquivo") && parametros["usar_arquivo"] = "true")

    if usarArquivo {
        ; Em modo arquivo as remessas de origem sao derivadas do proprio CSV.
        remessas := []
    } else {
        remessas := ListaDeRemessas(ParametroUnir(parametros, "remessas"))
    }
    tipoConta := ChaveTipoContaUnir(ParametroUnir(parametros, "tipo"))
    competencia := ValidarCompetenciaUnir(ParametroUnir(parametros, "competencia"))
    regra := RegraUnirRemessas(tipoConta)

    remessaDestino := ValidarRemessaUnica(ParametroUnir(parametros, "remessa"))
    datas := ValidarDatasDoMacro(
        ParametroUnir(parametros, "data_entrega"),
        ParametroUnir(parametros, "data_vencimento"))

    inicio := A_TickCount
    RegistrarInicioFluxo("Unir remessas", "remessas=" remessas.Length ", usar_arquivo=" usarArquivo)

    try {
        if usarArquivo {
            ; Modo arquivo: reaproveita um .csv ja gerado. Nao gera relatorio e
            ; nao desvincula nem apaga as remessas de origem.
            if !DirExist(Configuracao.PastaPlanilhas) {
                DirCreate(Configuracao.PastaPlanilhas)
                if !DirExist(Configuracao.PastaPlanilhas)
                    throw ErroFatal("Nao foi possivel preparar a pasta de planilhas."
                        , "ExecutarMacroUnirRemessas", Configuracao.PastaPlanilhas)
            }
            caminhoCsv := FileSelect(3, Configuracao.PastaPlanilhas, "Escolha o arquivo de contas", "CSV (*.csv)")
            if (caminhoCsv = "")
                throw ErroFatal("O operador cancelou a escolha do arquivo de contas."
                    , "ExecutarMacroUnirRemessas")
            relatorio := LerLinhasCsv(caminhoCsv)
            contasPorRemessa := LerContasPorRemessa(caminhoCsv, regra["coluna_conta"])
            ; As remessas de origem sao derivadas do CSV (coluna CD_REMESSA), na
            ; ordem em que aparecem, sem exigir que o operador as digite.
            remessas := []
            vistasRemessas := Map()
            indiceRemessaCsv := IndiceColunaCsv(relatorio["cabecalho"], "CD_REMESSA")
            for campos in relatorio["linhas"] {
                if (campos.Length <= indiceRemessaCsv)
                    continue
                remessaCsv := ExtrairDigitos(campos[indiceRemessaCsv + 1])
                if (remessaCsv = "" || vistasRemessas.Has(remessaCsv))
                    continue
                vistasRemessas[remessaCsv] := true
                remessas.Push(remessaCsv)
            }
            convenio := ResolverConvenio(parametros, contasPorRemessa, relatorio, regra, tipoConta)
            contas := ContasOrdenadas(contasPorRemessa, remessas)
        } else {
            textoGerador := remessas[1]
            Loop (remessas.Length - 1) {
                VerificarParada()
                textoGerador .= ", " remessas[A_Index + 1]
            }            ; O nome do .csv carrega as remessas informadas no formulario, para que o
            ; arquivo de um lote nao sobrescreva o de outro e seja identificavel
            ; depois (achado 4 da auditoria: perder o numero da remessa).
            nomeArquivo := "unir_remessas_" JoinTextos(remessas, "_")
            caminhoCsv := GerarRelatorioPersonalizado(
                regra["downs"], regra["rotulo"], textoGerador, nomeArquivo)

            relatorio := LerLinhasCsv(caminhoCsv)
            contasPorRemessa := LerContasPorRemessa(caminhoCsv, regra["coluna_conta"])
            PodarRelatoriosUnirRemessas(
                caminhoCsv, Configuracao.LimiteRelatoriosUnirRemessasRetidos)
            convenio := ResolverConvenio(parametros, contasPorRemessa, relatorio, regra, tipoConta)
            contas := ContasOrdenadas(contasPorRemessa, remessas)

            AvisarRemessaSemConta(contasPorRemessa, remessas)
            if !contas.Length
                return Map("categoria", CategoriaDoLote()
                    , "resumo", Configuracao.TextoUnirRemessasResumoSemConta)

            for remessa in remessas {
                if !TemConta(contasPorRemessa, remessa)
                    continue
                DesvincularRemessa(convenio, competencia, remessa)
            }
        }

        AvisarRemessaSemConta(contasPorRemessa, remessas)
        if !contas.Length
            return Map("categoria", CategoriaDoLote()
                , "resumo", Configuracao.TextoUnirRemessasResumoSemConta)

        ; Politica de fechamento da tela de Manutencao: fecha quando ha datas e
        ; nenhuma recusa que exige acao; caso contrario fica aberta para conferencia.
        podeFechar := (resultado) => DeveFecharTelaDaUniao(datas, resultado)
        suprimirImpressao := (resultado) => DeveFecharTelaDaUniao(datas, resultado)
        resultado := InserirContasNaRemessa(convenio, "", remessaDestino
            , tipoConta, contas, true, podeFechar, suprimirImpressao)
        Registrar(Configuracao.NivelRegistroDetalhe, "Unir remessas: insercao concluida; remessa destino=" resultado["remessa"] ".")
        retorno := ConcluirUniao(resultado, resultado["remessa"], remessas, datas)
        RegistrarFimFluxo("Unir remessas", (A_TickCount - inicio) & 0xFFFFFFFF
            , "remessas=" remessas.Length)
        return retorno
    } catch {
        ConverterFatosDoDiarioUnirRemessas(remessas)
        Registrar(Configuracao.NivelRegistroErro, "Unir remessas: falha durante a execucao.")
        throw
    }
}

ArquivoEhCsvUnirRemessas(nome, extensao) {
    prefixo := "unir_remessas"
    return (StrCompare(extensao, "csv", false) = 0
        && StrCompare(SubStr(nome, 1, StrLen(prefixo)), prefixo, false) = 0)
}

ContarCsvsUnirRemessas(pasta) {
    if !DirExist(pasta)
        throw Error("A pasta dos relatórios de Unir Remessas não existe: " pasta)
    total := 0
    Loop Files, pasta "\*.csv" {
        VerificarParada()
        if ArquivoEhCsvUnirRemessas(A_LoopFileName, A_LoopFileExt)
            total += 1
    }
    return total
}

PodarRelatoriosUnirRemessas(caminhoCsv, limite) {
    if (Type(limite) != "Integer" || limite < 1)
        throw ValueError("Limite de relatórios de Unir Remessas inválido")
    if !FileExist(caminhoCsv)
        throw Error("O CSV verificado de Unir Remessas não existe: " caminhoCsv)

    SplitPath(caminhoCsv, &nomeAtual, &pasta, &extensao)
    if !ArquivoEhCsvUnirRemessas(nomeAtual, extensao)
        throw ValueError("O CSV atual não segue o prefixo de Unir Remessas: " caminhoCsv)

    while (ContarCsvsUnirRemessas(pasta) > limite) {
        maisAntigo := ""
        maisAntigoData := ""
        maisAntigoNome := ""
        Loop Files, pasta "\*.csv" {
            VerificarParada()
            if !ArquivoEhCsvUnirRemessas(A_LoopFileName, A_LoopFileExt)
                continue
            if (StrCompare(A_LoopFileName, nomeAtual, false) = 0)
                continue

            dataModificacao := A_LoopFileTimeModified
            if (dataModificacao = "")
                throw Error("Não foi possível ler a data de modificação: " A_LoopFileFullPath)
            compararData := StrCompare(dataModificacao, maisAntigoData, true)
            if (maisAntigo != "" && (compararData > 0
                || (compararData = 0
                    && StrCompare(A_LoopFileName, maisAntigoNome, true) >= 0)))
                continue

            maisAntigo := A_LoopFileFullPath
            maisAntigoData := dataModificacao
            maisAntigoNome := A_LoopFileName
        }
        if (maisAntigo = "")
            throw Error("Não foi possível selecionar um CSV antigo para retenção em " pasta)

        FileDelete(maisAntigo)
        if FileExist(maisAntigo)
            throw Error("Não foi possível remover o CSV antigo de Unir Remessas: " maisAntigo)
    }
}

ConverterFatosDoDiarioUnirRemessas(remessas) {
    origens := JoinTextos(remessas, ", ")
    remessasSalvas := Map()
    for fato in FatosDoDiario() {
        if (fato["tipo"] = "remessa_salva"
            && fato.Has("remessa") && fato["remessa"] != "")
            remessasSalvas[fato["remessa"]] := true
    }

    for fato in FatosDoDiario() {
        tipo := fato["tipo"]
        remessa := (fato.Has("remessa") && fato["remessa"] != "") ? fato["remessa"] : ""
        switch tipo {
            case "remessa_criada":
                if (remessa != "")
                    AdicionarItem(Configuracao.NivelItemInformativo, remessa " | " origens, "Remessa criada.")
            case "conta_inserida":
                quantidade := fato.Has("quantidade") ? fato["quantidade"] : 0
                if (remessa != "")
                    AdicionarItem(Configuracao.NivelItemInformativo, remessa " | " origens
                        , quantidade " conta(s) inserida(s) até a falha.")
            case "contas_desvinculadas":
                quantidade := fato.Has("quantidade") ? fato["quantidade"] : 0
                if (remessa != "")
                    AdicionarItem(Configuracao.NivelItemInformativo, "— | " remessa
                        , quantidade " conta(s) desvinculada(s).")
            case "remessa_excluida":
                if (remessa != ""
                    && RemessaDeOrigemUnir(remessa, remessas)
                    && remessasSalvas.Has(remessa))
                    AdicionarItem(Configuracao.NivelItemInformativo, "— | " remessa, "Remessa excluída.")
            case "protocolo_salvo":
                protocolo := (fato.Has("protocolo") && fato["protocolo"] != "") ? fato["protocolo"] : "—"
                AdicionarItem(Configuracao.NivelItemInformativo, protocolo " | "
                    (remessa != "" ? remessa : "—"), "Protocolo salvo.")
            case "tiss_log_erro":
                caminho := (fato.Has("caminho") && fato["caminho"] != "") ? fato["caminho"] : "—"
                if (remessa != "") {
                    temRegerar := false
                    for outroFato in FatosDoDiario() {
                        if (outroFato["tipo"] = "tiss_regerar_lotes"
                            && outroFato.Has("remessa") && outroFato["remessa"] = remessa)
                            temRegerar := true
                    }
                    if temRegerar
                        AdicionarItem(Configuracao.NivelItemExigeAcao, remessa " | " origens
                            , TextoDaRemessa(Configuracao.TextoRemessaXmlErroMvRegerado, ["{caminho}", caminho]))
                    else
                        AdicionarItem(Configuracao.NivelItemExigeAcao, remessa " | " origens
                            , TextoDaRemessa(Configuracao.TextoRemessaXmlErroMv, ["{caminho}", caminho]))
                }
            case "tiss_regerar_lotes":
                caminho := (fato.Has("caminho") && fato["caminho"] != "") ? fato["caminho"] : "—"
                if (remessa != "") {
                    temErro := false
                    for outroFato in FatosDoDiario() {
                        if (outroFato["tipo"] = "tiss_log_erro"
                            && outroFato.Has("remessa") && outroFato["remessa"] = remessa)
                            temErro := true
                    }
                    if temErro
                        continue
                    AdicionarItem(Configuracao.NivelItemAviso, remessa " | " origens
                        , TextoDaRemessa(Configuracao.TextoRemessaXmlRegerado, ["{caminho}", caminho]))
                }
            default:
                continue
        }
    }
}

RemessaDeOrigemUnir(remessa, origens) {
    for origem in origens {
        if (remessa = origem)
            return true
    }
    return false
}

; Fecha a tela de Manutencao quando ha datas e nenhuma recusa que exige acao.
; Caso contrario fica aberta: o operador precisa conferir o estado da remessa.
DeveFecharTelaDaUniao(datas, resultado) {
    if !datas["fechar"]
        return false
    for recusada in resultado["recusadas"] {
        recusa := RecusaDaConta(recusada["motivo"])
        if (recusa["nivel"] = Configuracao.NivelItemExigeAcao)
            return false
    }
    return true
}

ParametroUnir(parametros, id) {
    if !(parametros is Map) || !parametros.Has(id)
        throw ValueError("Parâmetro " id " ausente", "ParametroUnir", id)
    return parametros[id]
}

; A lista sai na ordem digitada, nao na ordem do arquivo: o operador ve as
; contas das remessas que ele pediu, na ordem em que pediu. Conta repetida em
; outra remessa do relatorio entra uma vez — mandar duas vezes daria recusa
; "conta ja na remessa" na segunda.
ContasOrdenadas(contasPorRemessa, remessas) {
    contas := []
    vistas := Map()
    for remessa in remessas {
        if !TemConta(contasPorRemessa, remessa)
            continue
        for conta in contasPorRemessa[remessa] {
            if vistas.Has(conta)
                continue
            vistas[conta] := true
            contas.Push(conta)
        }
    }
    return contas
}

TemConta(contasPorRemessa, remessa) {
    return contasPorRemessa.Has(remessa) && (contasPorRemessa[remessa].Length > 0)
}

AvisarRemessaSemConta(contasPorRemessa, remessas) {
    for remessa in remessas {
        if !TemConta(contasPorRemessa, remessa)
            AdicionarItem(Configuracao.NivelItemAviso, "— | " remessa
                , Configuracao.TextoUnirRemessasRemessaSemContas)
    }
}

; ─── O convenio ────────────────────────────────────────────────────────────
; Ambulatorial le a coluna do relatorio; hospitalar depende do formulario,
; porque o relatorio dele nao tem coluna de convenio. Nos dois casos uma
; remessa sozinha nao pode seguir sem convênio — o fluxo recusa antes.
ResolverConvenio(parametros, contasPorRemessa, relatorio, regra, tipoConta) {
    lido := ConvenioPorRemessa(contasPorRemessa, relatorio, ConvenioDoRelatorio(regra))
    if !lido["precisa_do_formulario"]
        return lido["convenio"]
    return ValidarConvenioDoFormulario(ParametroUnir(parametros, "convenio"), tipoConta)
}

; A competencia e obrigatoria neste macro, e a forma (mm/aaaa, aceitando
; AAAA-MM da tela) e a regra compartilhada com o outro macro do FFCV.
ValidarCompetenciaUnir(texto) {
    if Type(texto) != "String" || Trim(texto) = ""
        throw ValueError("Informe a competência (recebido: "
            DescreverValorRecusado(texto) ")", "ValidarCompetenciaUnir", texto)
    return ValidarCompetenciaRemessa(texto)
}

; ─── Fechar e gerar XML ────────────────────────────────────────────────────
; A remessa de destino e a unica que recebeu contas. Ela so fecha e gera XML
; quando nao tem item de aviso nem conta que exige acao — a mesma regra da
; remessa por protocolo, porque os dois motivos sao os mesmos: XML de
; remessa incompleta desvia o rastreio do hospital.
ConcluirUniao(resultado, numeroRemessa, remessas, datas) {
    rotulo := RotuloDaRemessa(numeroRemessa, remessas)

    for conta in resultado["aceitas"]
        ; A conta inserida e rastro, nao decisão do operador: vai para o arquivo.
        Registrar(Configuracao.NivelRegistroDetalhe
            , TextoDaRemessa(Configuracao.TextoRemessaContaInserida
                , ["{conta}", conta]))

    for recusada in resultado["recusadas"] {
        recusa := RecusaDaConta(recusada["motivo"])
        AdicionarItem(recusa["nivel"], rotulo
            , TextoDaRemessa(Configuracao.TextoRemessaContaRecusada
                , ["{conta}", recusada["conta"]
                , "{motivo}", recusa["texto"]]))
    }

    AdicionarItem(Configuracao.NivelItemInformativo, rotulo
        , TextoDaRemessa(Configuracao.TextoUnirRemessasResumoRemessa
            , ["{quantidade}", resultado["aceitas"].Length]))

    itensDa := ItensDoRotulo(rotulo)
    if datas["fechar"] && !RemessaBarrada(itensDa) {
        fechamento := FecharRemessa(numeroRemessa, datas["entrega"], datas["vencimento"])
        jaEstavaFechada := AdicionarAvisoRemessaJaFechada(fechamento["eventos"], rotulo)
        if !jaEstavaFechada
            AdicionarItem(Configuracao.NivelItemInformativo, rotulo
                , TextoDaRemessa(Configuracao.TextoRemessaFechada
                    , ["{entrega}", datas["entrega"]
                    , "{vencimento}", datas["vencimento"]]))
        AdicionarItensDeImpressao(fechamento["eventos"], rotulo)

        caminho := GerarXmlTiss(numeroRemessa)
        AdicionarResultadoXmlTiss(numeroRemessa, rotulo, caminho)
    } else if datas["fechar"] {
        AdicionarItem(Configuracao.NivelItemAviso, rotulo
            , Configuracao.TextoRemessaPoupada)
    }

    return Map("categoria", CategoriaDoLote()
        , "resumo", TextoDaRemessa(Configuracao.TextoUnirRemessasResumoMacro
            , ["{quantidade}", remessas.Length]))
}
