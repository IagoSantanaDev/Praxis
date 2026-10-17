; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Auxiliares da tela de manutencao de remessa: onde esta cada imagem,
; o que entra e o que sai antes de o MV ser tocado, e o significado de cada
; popup de erro.

; O caminho de uma imagem depende do modo em que o Praxis esta rodando, entao
; ele e resolvido no uso e nunca em constante de topo. O nome e o mesmo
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
        case "erro_conta_outra_remessa":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaErroContaOutraRemessaSource,
                Configuracao.CaminhoImagemFfcvRemessaErroContaOutraRemessaDistribuicao
            ])
        case "consulta_sem_registros":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaConsultaSemRegistrosSource,
                Configuracao.CaminhoImagemFfcvRemessaConsultaSemRegistrosDistribuicao
            ])
        case "remessa_excluida":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaRemessaExcluidaSource,
                Configuracao.CaminhoImagemFfcvRemessaRemessaExcluidaDistribuicao
            ])
        case "campo_conta":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaCampoContaSource,
                Configuracao.CaminhoImagemFfcvRemessaCampoContaDistribuicao
            ])
        case "popup_aberto":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemFfcvRemessaPopupAbertoSource,
                Configuracao.CaminhoImagemFfcvRemessaPopupAbertoDistribuicao
            ])
        default:
            throw ValueError("Imagem da tela de remessa desconhecida (recebido: "
                DescreverValorRecusado(nome) ")", "CaminhoImagemFfcvRemessa", nome)
    }
}

; Entrada recusada antes de o MV ser tocado. O MV aceita o texto que receber e
; nao devolve sinal, entao um valor errado aqui vira remessa errada.
ValidarInsercaoRemessa(convenio, competencia, remessa, tipo, contas, imprimir) {
    if !DigitosValidos(convenio)
        throw ValueError("O código do convênio deve conter apenas dígitos (recebido: "
            DescreverValorRecusado(convenio) ")", "ValidarInsercaoRemessa", convenio)

    if (competencia != "" && !CompetenciaValida(competencia))
        throw ValueError("A competência deve vir como mm/aaaa quando preenchida (recebido: "
            DescreverValorRecusado(competencia) ")", "ValidarInsercaoRemessa", competencia)

    if (remessa != "" && !RemessaValida(remessa))
        throw ValueError("A remessa deve conter somente dígitos e no mínimo "
            Configuracao.DigitosRemessaMin " dígitos quando preenchida (recebido: "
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

    ; Imprimir nao e validado por tipo: a validacao decide por teste de verdade.
    ; Em v2.0.30 `x is Boolean` nao
    ; reconhece nem o proprio literal true, medido, entao exigir Boolean aqui
    ; recusaria entrada legitima.
    return true
}

; A desvinculacao tem menos entradas que a insercao e uma delas nao tem
; alternativa: o numero da remessa e obrigatorio. Desvincular sem saber qual
; remessa e abrir a tela do FFCV para esvaziar a remessa errada, e o roteiro nao
; tem ramo para isso (Para fluxo de ffcv para desvincular.txt:90).
ValidarDesvinculacao(convenio, competencia, remessa) {
    if !DigitosValidos(convenio)
        throw ValueError("O código do convênio deve conter apenas dígitos (recebido: "
            DescreverValorRecusado(convenio) ")", "ValidarDesvinculacao", convenio)

    if (competencia != "" && !CompetenciaValida(competencia))
        throw ValueError("A competência deve vir como mm/aaaa quando preenchida (recebido: "
            DescreverValorRecusado(competencia) ")", "ValidarDesvinculacao", competencia)

    if !RemessaValida(remessa)
        throw ValueError("Informe uma remessa com somente dígitos e no mínimo "
            Configuracao.DigitosRemessaMin " dígitos (recebido: "
            DescreverValorRecusado(remessa) ")", "ValidarDesvinculacao", remessa)

    return true
}

; Só a forma. A competência é **mm/aaaa** — só mês e ano, sem dia — e a data de
; entrega e de vencimento são dd/mm/aaaa. Mes impossivel e problema do MV, que
; recusa a data na tela; o que se valida aqui e não levar texto livre, e a mesma
; forma `dd/aaaa` serve para `mm/aaaa` porque o que interessa é o padrão.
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
    reconhecimento["outra_remessa"] := CaminhoImagemFfcvRemessa("erro_conta_outra_remessa")
    return reconhecimento
}

; O que cada recusa significa para quem consome o resultado: o texto que o
; operador le e o nivel do item que ela vira. Fica aqui, e nao no macro, porque o
; nivel nao e escolha de quem consome: um popup de erro exige acao em qualquer
; macro que use esta tela. O texto e o nivel sao os das duas natures do popup —
; erro exige acao, aviso so avisa — e os dois barram o fechamento da remessa.
; `campo_vazio` nao entra: o popup fecha e a conta e reenviada, e so vira erro
; fatal quando o reenvio estoura.
RecusaDaConta(motivo) {
    recusas := Map()
    recusas["ja_inclusa"] := Map("nivel", Configuracao.NivelItemAviso
        , "texto", Configuracao.TextoFfcvRemessaMotivoJaInclusa)
    recusas["conta_aberta"] := Map("nivel", Configuracao.NivelItemExigeAcao
        , "texto", Configuracao.TextoFfcvRemessaMotivoContaAberta)
    recusas["fora_do_filtro"] := Map("nivel", Configuracao.NivelItemExigeAcao
        , "texto", Configuracao.TextoFfcvRemessaMotivoForaDoFiltro)
    recusas["outra_remessa"] := Map("nivel", Configuracao.NivelItemExigeAcao
        , "texto", Configuracao.TextoFfcvRemessaMotivoOutraRemessa)

    if !recusas.Has(motivo)
        throw ValueError("Recusa fora do contrato da tela de manutencao de remessa: "
            DescreverValorRecusado(motivo), "RecusaDaConta", motivo)
    return recusas[motivo]
}

; Popup desconhecido e modal inesperado, e modal inesperado e fatal. As
; cinco recusas conhecidas nao param o lote: elas viram resultado por conta, e
; quem escreve o item e o macro — a tela so diz o que o popup era.
ClassificarErroConta(modal) {
    caminhos := []
    chaves := []
    for chave, caminho in ImagensErroConta() {
        caminhos.Push(caminho)
        chaves.Push(chave)
    }

    indice := AguardarImagem(modal, caminhos, AreaCliente(modal), Configuracao.TimeoutControle)
    if (indice = 0)
        throw ErroFatal("O FFCV recusou a conta com um aviso que não é um dos cinco conhecidos: "
            chaves.Length " imagens verificadas.", "ClassificarErroConta")
    return chaves[indice]
}