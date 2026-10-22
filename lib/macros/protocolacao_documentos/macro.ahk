; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Macro de protocolacao de documentos: le as remessas informadas, gera o
; relatorio de contas no FFCV e envia as contas do MOV DOC em protocolo.
; Nenhum passo opcional e nenhuma tela e chamada por este arquivo: quem casa
; janela, coordenada e tecla e a camada de telas.

ExecutarMacroProtocolacaoDocumentos(parametros) {
    remessas := ListaDeRemessas(ParametroProtocolacao(parametros, "remessas"))
    setorAtual := ValidarSetorProtocolacaoDocumentos("Setor atual", ParametroProtocolacao(parametros, "setor_atual"))
    setorEnvio := ValidarSetorProtocolacaoDocumentos("Setor de envio", ParametroProtocolacao(parametros, "setor_envio"))
    tipo := ChaveTipoProtocolacaoDocumentos(ParametroProtocolacao(parametros, "tipo"))
    imprimir := ParametroProtocolacao(parametros, "imprimir") = "true"
    umaRemessaUmProtocolo := ParametroProtocolacao(parametros, "uma_remessa_um_protocolo") = "true"
    quantidadeCopias := parametros.Has("quantidade_copias") ? parametros["quantidade_copias"] : ""

    inicio := A_TickCount
    RegistrarInicioFluxo("Protocolação de documentos", "remessas=" remessas.Length)

    try {
        regra := RegraProtocolacaoDocumentos(tipo)
        ; O campo TEdit1 recebe a lista como texto CSV; a lista tipada segue abaixo
        ; para agrupar as contas na ordem digitada.
        textoGerador := remessas[1]
        Loop (remessas.Length - 1) {
            VerificarParada()
            textoGerador .= ", " remessas[A_Index + 1]
        }
        caminhoCsv := GerarRelatorioPersonalizado(
            regra["downs"], regra["rotulo"], textoGerador, regra["nome_arquivo"])

        contasPorRemessa := LerContasPorRemessa(caminhoCsv, regra["coluna_conta"])
        agrupamento := AgruparContasPorRemessa(contasPorRemessa, remessas)

        for deixada in agrupamento["deixadas"]
            AdicionarItem(Configuracao.NivelItemAviso, "— | " deixada["remessa"]
                , StrReplace(Configuracao.TextoEnvioRemessaForaDaLista, "{quantidade}", deixada["quantidade"]))

        gruposComContas := []
        for grupo in agrupamento["grupos"] {
            if (grupo["contas"].Length)
                gruposComContas.Push(grupo)
            else
                AdicionarItem(Configuracao.NivelItemAviso, "— | " grupo["remessa"]
                    , Configuracao.TextoEnvioRemessaSemContas)
        }

        ; Politica de fechamento da tela de Envio: com "uma remessa = um protocolo"
    ; a tela fecha; sem o checkbox, ela fica aberta para conferencia.
    podeFechar := umaRemessaUmProtocolo ? "" : ((r) => false)

    envios := umaRemessaUmProtocolo
            ? EnviarPorRemessa(gruposComContas, setorAtual, setorEnvio, tipo, imprimir, quantidadeCopias, podeFechar)
            : EnviarTudoJunto(gruposComContas, setorAtual, setorEnvio, tipo, imprimir, quantidadeCopias, podeFechar)

        resultadoMacro := FormarResultadoProtocolacaoDocumentos(envios)
        RegistrarFimFluxo("Protocolação de documentos", (A_TickCount - inicio) & 0xFFFFFFFF
            , "remessas=" remessas.Length)
        return resultadoMacro
    } catch {
        ConverterFatosDoDiarioProtocolacaoDocumentos()
        Registrar(Configuracao.NivelRegistroErro, "Protocolação de documentos: falha durante a execução.")
        throw
    }
}

ConverterFatosDoDiarioProtocolacaoDocumentos() {
    for fato in FatosDoDiario() {
        tipo := fato["tipo"]
        remessa := (fato.Has("remessa") && fato["remessa"] != "") ? fato["remessa"] : "—"
        protocolo := (fato.Has("protocolo") && fato["protocolo"] != "") ? fato["protocolo"] : "—"
        switch tipo {
            case "remessa_criada":
                AdicionarItem(Configuracao.NivelItemInformativo, remessa " | " protocolo, "Remessa criada.")
            case "conta_inserida":
                quantidade := fato.Has("quantidade") ? fato["quantidade"] : 0
                AdicionarItem(Configuracao.NivelItemInformativo, remessa " | " protocolo
                    , quantidade " conta(s) inserida(s) até a falha.")
            case "remessa_salva":
                AdicionarItem(Configuracao.NivelItemInformativo, remessa " | " protocolo, "Remessa salva.")
            case "contas_desvinculadas":
                quantidade := fato.Has("quantidade") ? fato["quantidade"] : 0
                AdicionarItem(Configuracao.NivelItemInformativo, remessa " | " protocolo
                    , quantidade " conta(s) desvinculada(s).")
            case "remessa_excluida":
                AdicionarItem(Configuracao.NivelItemInformativo, remessa " | " protocolo, "Remessa excluída.")
            case "protocolo_salvo":
                AdicionarItem(Configuracao.NivelItemInformativo, protocolo " | " remessa, "Protocolo salvo.")
            case "baixa_salva":
                AdicionarItem(Configuracao.NivelItemInformativo, protocolo, "Baixa salva.")
            default:
                continue
        }
    }
}

ParametroProtocolacao(parametros, id) {
    if !(parametros is Map) || !parametros.Has(id)
        throw ValueError("Parâmetro " id " ausente", "ParametroProtocolacao", id)
    return parametros[id]
}

; Uma chamada por remessa, na ordem digitada, e um protocolo por remessa.
EnviarPorRemessa(grupos, setorAtual, setorEnvio, tipo, imprimir, quantidadeCopias, podeFechar := "") {
    envios := []
    for grupo in grupos {
        envio := EnviarContasComContextoDeRemessas(
            grupo["contas"], [grupo["remessa"]], setorAtual, setorEnvio
            , tipo, imprimir, quantidadeCopias, podeFechar)
        registro := Map(
            "remessas", [grupo["remessa"]],
            "protocolo", envio["resultado"],
            "contas", grupo["contas"].Length
        )
        envios.Push(registro)
        RegistrarEnvioProtocolacao(registro)
        AdicionarItensDeEnvio(envio["eventos"])
        AdicionarItensDeImpressao(envio["eventos"], envio["resultado"])
    }
    return envios
}

EnviarContasComContextoDeRemessas(contas, remessas, setorAtual, setorEnvio, tipo, imprimir, quantidadeCopias, podeFechar := "") {
    DefinirContextoRegistro(JoinTextos(remessas, ", "), "")
    inicio := A_TickCount
    RegistrarInicioFluxo("Protocolação de documentos", "remessas=" remessas.Length)

    try {
        return EnviarContasDocumentos(
            contas, setorAtual, setorEnvio, tipo, imprimir, quantidadeCopias, podeFechar)
    } finally {
        LimparContextoRegistro()
    }
}

RegistrarEnvioProtocolacao(envio) {
    AdicionarItem(Configuracao.NivelItemInformativo, envio["protocolo"]
        . " | " JoinTextos(envio["remessas"], ", ")
        , StrReplace(Configuracao.TextoEnvioProtocoloGerado, "{quantidade}", envio["contas"]))
}

; Os tres eventos que a tela de Envio devolve, com o nivel e o texto que este
; macro escolhe mostrar. Evento de outra tela passa direto: quem cuida da
; impressao e AdicionarItensDeImpressao.
AdicionarItensDeEnvio(eventos) {
    ; A tela de Envio fala pelo arquivo; o que o operador precisa ver na tela
    ; e o protocolo gerado e a impressao. Os tres avisos por conta (conta que
    ; nao entrou, documento pendente, setor corrigido) vão ao arquivo como
    ; detalhe — sao rastreio tecnico, nao decisão do operador.
    for evento in eventos {
        switch evento["tipo"] {
            case "conta_aviso_repetido":
                Registrar(Configuracao.NivelRegistroDetalhe
                    , evento["conta"] " | " Configuracao.TextoEnvioContaAvisoRepetido)
            case "documento_pendente_baixado":
                Registrar(Configuracao.NivelRegistroDetalhe
                    , evento["conta"] " | " Configuracao.TextoEnvioDocumentoPendenteBaixado)
            case "setor_divergente_corrigido":
                Registrar(Configuracao.NivelRegistroDetalhe
                    , evento["conta"] " | " Configuracao.TextoEnvioSetorDivergenteCorrigido)
        }
    }
}

; Sem o checkbox marcado, todas as remessas informadas vao em uma chamada so e
; saem em um protocolo so.
EnviarTudoJunto(grupos, setorAtual, setorEnvio, tipo, imprimir, quantidadeCopias, podeFechar := "") {
    contas := []
    remessas := []
    for grupo in grupos {
        if grupo["contas"].Length
            remessas.Push(grupo["remessa"])
        for conta in grupo["contas"]
            contas.Push(conta)
    }

    if !contas.Length
        return []
    envio := EnviarContasComContextoDeRemessas(
        contas, remessas, setorAtual, setorEnvio, tipo, imprimir, quantidadeCopias, podeFechar)
    registro := Map(
        "remessas", remessas,
        "protocolo", envio["resultado"],
        "contas", contas.Length
    )
    RegistrarEnvioProtocolacao(registro)
    AdicionarItensDeEnvio(envio["eventos"])
    AdicionarItensDeImpressao(envio["eventos"], envio["resultado"])
    return [registro]
}

FormarResultadoProtocolacaoDocumentos(envios) {
    categoria := CategoriaDoLote()

    if !envios.Length
        return Map("categoria", categoria, "resumo", Configuracao.TextoEnvioResumoSemEnvio)
    if (envios.Length = 1)
        return Map("categoria", categoria, "resumo", StrReplace(
            Configuracao.TextoEnvioResumoUmProtocolo, "{quantidade}", envios[1]["contas"]))

    totalContas := 0
    for envio in envios
        totalContas += envio["contas"]
    return Map("categoria", categoria, "resumo", StrReplace(StrReplace(
        Configuracao.TextoEnvioResumoVariosProtocolos, "{quantidade}", envios.Length)
        , "{contas}", totalContas))
}