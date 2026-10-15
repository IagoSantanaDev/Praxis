; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Auxiliares da tela de manutencao de remessa: onde esta cada imagem,
; o que entra e o que sai antes de o MV ser tocado, e o significado de cada
; popup de erro.

; O caminho de uma imagem depende do modo em que o Praxis esta rodando, entao
; ele e resolvido no uso e nunca em constante de topo (1.8). O nome e o mesmo
; da chave em configuracao.json.
CaminhoImagemFfcvRemessa(nome) {
    switch nome {
        case "consulta_habilitada":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaConsultaHabilitadaSource,
                Configuracao.CaminhoImagemFfcvRemessaConsultaHabilitadaDistribuicao
            ])
        case "lista_valores":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaListaValoresSource,
                Configuracao.CaminhoImagemFfcvRemessaListaValoresDistribuicao
            ])
        case "dados_controles":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaDadosControlesSource,
                Configuracao.CaminhoImagemFfcvRemessaDadosControlesDistribuicao
            ])
        case "campo_tipo":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaCampoTipoSource,
                Configuracao.CaminhoImagemFfcvRemessaCampoTipoDistribuicao
            ])
        case "remessa_criada":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaRemessaCriadaSource,
                Configuracao.CaminhoImagemFfcvRemessaRemessaCriadaDistribuicao
            ])
        case "popup_conta":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaPopupContaSource,
                Configuracao.CaminhoImagemFfcvRemessaPopupContaDistribuicao
            ])
        case "conta_inserida":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaContaInseridaSource,
                Configuracao.CaminhoImagemFfcvRemessaContaInseridaDistribuicao
            ])
        case "erro_conta_aberta":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaErroContaAbertaSource,
                Configuracao.CaminhoImagemFfcvRemessaErroContaAbertaDistribuicao
            ])
        case "erro_campo_obrigatorio":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaErroCampoObrigatorioSource,
                Configuracao.CaminhoImagemFfcvRemessaErroCampoObrigatorioDistribuicao
            ])
        case "erro_conta_ja_inclusa":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaErroContaJaInclusaSource,
                Configuracao.CaminhoImagemFfcvRemessaErroContaJaInclusaDistribuicao
            ])
        case "erro_fora_do_filtro":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaErroForaDoFiltroSource,
                Configuracao.CaminhoImagemFfcvRemessaErroForaDoFiltroDistribuicao
            ])
        case "erro_conta_indisponivel":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaErroContaIndisponivelSource,
                Configuracao.CaminhoImagemFfcvRemessaErroContaIndisponivelDistribuicao
            ])
        default:
            throw ValueError("Imagem da tela de remessa desconhecida (recebido: "
                DescreverValorRecusado(nome) ")", "CaminhoImagemFfcvRemessa", nome)
    }
}

; Entrada recusada antes de o MV ser tocado. O MV aceita o texto que receber e
; nao devolve sinal, entao um valor errado aqui vira remessa errada.
ValidarInsercaoRemessa(convenio, competencia, remessa, tipo, contas, imprimir
    , dataEntrega, dataVencimento) {
    if !DigitosValidos(convenio)
        throw ValueError("O código do convênio deve conter apenas dígitos (recebido: "
            DescreverValorRecusado(convenio) ")", "ValidarInsercaoRemessa", convenio)

    if (competencia != "" && !CompetenciaValida(competencia))
        throw ValueError("A competência deve vir como dd/aaaa quando preenchida (recebido: "
            DescreverValorRecusado(competencia) ")", "ValidarInsercaoRemessa", competencia)

    if (remessa != "" && !RemessaValida(remessa))
        throw ValueError("A remessa deve conter apenas dígitos quando preenchida (recebido: "
            DescreverValorRecusado(remessa) ")", "ValidarInsercaoRemessa", remessa)

    if !(tipo is String) || !FFCV_REMESSA_TIPO_CODIGO.Has(tipo)
        || !FFCV_REMESSA_TIPO_COMBO.Has(tipo)
        throw ValueError("Tipo de conta desconhecido (recebido: "
            DescreverValorRecusado(tipo) ")", "ValidarInsercaoRemessa", tipo)

    if !(contas is Array) || (contas.Length = 0)
        throw ValueError("Informe ao menos uma conta para inserir na remessa (recebido: "
            DescreverValorRecusado(contas) ")", "ValidarInsercaoRemessa", contas)

    for conta in contas {
        if !ContaValida(conta)
            throw ValueError("Conta inválida (recebido: " DescreverValorRecusado(conta)
                ")", "ValidarInsercaoRemessa", conta)
    }

    ; Imprimir nao e validado por tipo: EnviarContasDocumentos (1.32) tambem
    ; nao valida e decide por teste de verdade. Em v2.0.30 `x is Boolean` nao
    ; reconhece nem o proprio literal true, medido, entao exigir Boolean aqui
    ; recusaria entrada legitima.
    ValidarDatasInsercao(dataEntrega, dataVencimento)
    return true
}

; So o pareamento. O formato dd/mm/aaaa e do fluxo de fechamento de remessa, que
; e quem dona os campos: la a recusa acontece antes de o MV ser tocado e a tela
; daqui ja inseriu as contas, entao duplicar a regra aqui seria copiar a regra
; de outra tela sem dono.
ValidarDatasInsercao(dataEntrega, dataVencimento) {
    if !((dataEntrega = "") && (dataVencimento = ""))
        && !((dataEntrega != "") && (dataVencimento != ""))
        throw ValueError("Informe as duas datas de entrega e vencimento, ou nenhuma (recebido: "
            DescreverValorRecusado(dataEntrega) " / " DescreverValorRecusado(dataVencimento) ")"
            , "ValidarDatasInsercao", [dataEntrega, dataVencimento])
    return true
}

; So o formato. Dia e mes impossiveis sao problema do MV, que recusa a data na
; tela; o que o fluxo precisa e nao levar texto livre para o campo. A competencia
; e dd/aaaa no roteiro do macro, e o mesmo padrao de dd/aaaa serve para mm/aaaa,
; porque o que se valida aqui e a forma.
CompetenciaValida(competencia) {
    return RegExMatch(competencia, "^\d{2}/\d{4}$")
}

; Os tres ClassNN que dependem do estado da remessa. A competencia nao entra
; aqui: ela e sempre Edit3 e mora em constante propria. A data de hoje da
; remessa nova e o tipo mudam conforme exista competencia, e o campo de conta
; depende de dois estados independentes: se a remessa ja existia ou esta sendo
; criada nesta execucao, e se ha competencia (Para fluxo de ffcv.txt:141-144).
; Sao ClassNN medidos em janelas diferentes, portanto nao sao o mesmo controle
; por construcao.
CamposDaRemessa(remessaInformada, competenciaInformada) {
    return Map(
        "data", competenciaInformada
            ? FFCV_REMESSA_CAMPO_DATA_COM_COMPETENCIA
            : FFCV_REMESSA_CAMPO_DATA_SEM_COMPETENCIA,
        "tipo", competenciaInformada
            ? FFCV_REMESSA_CAMPO_TIPO_COM_COMPETENCIA
            : FFCV_REMESSA_CAMPO_TIPO_SEM_COMPETENCIA,
        "conta", ContaDaRemessa(remessaInformada, competenciaInformada))
}

ContaDaRemessa(remessaInformada, competenciaInformada) {
    if remessaInformada
        return competenciaInformada
            ? FFCV_REMESSA_CAMPO_CONTA_EXISTENTE_COM_COMPETENCIA
            : FFCV_REMESSA_CAMPO_CONTA_EXISTENTE_SEM_COMPETENCIA
    return competenciaInformada
        ? FFCV_REMESSA_CAMPO_CONTA_NOVA_COM_COMPETENCIA
        : FFCV_REMESSA_CAMPO_CONTA_NOVA_SEM_COMPETENCIA
}

; As cinco recusas do MV, cada uma com a imagem que a prova. A ordem do Map e a
; ordem em que o ImageSearch procura, e o indice devolvido por AguardarImagem
; aponta para esta mesma lista de chaves.
ImagensErroConta() {
    reconhecimento := Map()
    reconhecimento["campo_vazio"] := CaminhoImagemFfcvRemessa("erro_campo_obrigatorio")
    reconhecimento["ja_inclusa"] := CaminhoImagemFfcvRemessa("erro_conta_ja_inclusa")
    reconhecimento["conta_aberta"] := CaminhoImagemFfcvRemessa("erro_conta_aberta")
    reconhecimento["fora_do_filtro"] := CaminhoImagemFfcvRemessa("erro_fora_do_filtro")
    reconhecimento["indisponivel"] := CaminhoImagemFfcvRemessa("erro_conta_indisponivel")
    return reconhecimento
}

; Popup desconhecido e modal inesperado, e modal inesperado e fatal (1.3). As
; cinco recusas conhecidas nao param o lote: elas viram resultado por conta e
; quem decide o nivel do item e o macro.
ClassificarErroConta(modal) {
    caminhos := []
    chaves := []
    for chave, caminho in ImagensErroConta() {
        caminhos.Push(caminho)
        chaves.Push(chave)
    }

    indice := AguardarImagem(modal, caminhos, AreaCliente(modal), 0)
    if (indice = 0)
        throw ErroFatal("O FFCV recusou a conta com um aviso que não é um dos cinco conhecidos: "
            chaves.Length " imagens verificadas.", "ClassificarErroConta")
    return chaves[indice]
}