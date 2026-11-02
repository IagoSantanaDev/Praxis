; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Auxiliares da tela de manutencao de remessa: onde esta cada imagem,
; o que entra e o que sai antes de o MV ser tocado, e o significado de cada
; popup de erro.

; O caminho de uma imagem depende do modo em que o Praxis esta rodando, entao
; ele e resolvido no uso e nunca em constante de topo. O nome e o mesmo
; da chave em configuracao.json.
CaminhoImagemFfcvRemessa(nome) {
    mensagem := "Imagem da tela de remessa desconhecida (recebido: " DescreverValorRecusado(nome) ")"
    return CaminhoImagemConfigurada("ffcv_remessa", nome
        , mensagem, "CaminhoImagemFfcvRemessa")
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

; A Descricao da Fatura recebe o mes por extenso, e o mes sai da competencia
; `mm/aaaa` que ja passou por CompetenciaValida. Mes fora de 01..12 nao tem nome:
; o MV aceitaria a descricao errada, entao a recusa e nomeada aqui, antes de
; qualquer escrita na tela.
NomeDoMesDaCompetencia(competencia) {
    mes := SubStr(competencia, 1, 2)
    if !FFCV_REMESSA_MESES.Has(mes)
        throw ValueError("Competência sem mês de 01 a 12 (recebido: "
            DescreverValorRecusado(competencia) ")", "NomeDoMesDaCompetencia", competencia)
    return FFCV_REMESSA_MESES[mes]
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

; As sete recusas do MV, cada uma com a imagem que a prova. A ordem do Map e a
; ordem em que o ImageSearch procura, e o indice devolvido por AguardarImagem
; aponta para esta mesma lista de chaves.
ImagensErroConta() {
    reconhecimento := Map()
    reconhecimento["campo_vazio"] := CaminhoImagemFfcvRemessa("erro_campo_obrigatorio")
    reconhecimento["ja_inclusa"] := CaminhoImagemFfcvRemessa("erro_conta_ja_inclusa")
    reconhecimento["conta_aberta"] := CaminhoImagemFfcvRemessa("erro_conta_aberta")
    reconhecimento["fora_do_filtro"] := CaminhoImagemFfcvRemessa("erro_fora_do_filtro")
    reconhecimento["outra_remessa"] := CaminhoImagemFfcvRemessa("erro_conta_outra_remessa")
    reconhecimento["remessa_conflitante"] := CaminhoImagemFfcvRemessa("erro_conta_remessa_conflitante")
    reconhecimento["tipo_diferente"] := CaminhoImagemFfcvRemessa("erro_tipo_diferente_remessa")
    return reconhecimento
}

; O que cada recusa significa para quem consome o resultado: o texto que o
; operador le e o nivel do item que ela vira. Fica aqui, e nao no macro, porque o
; nivel nao e escolha de quem consome: um popup de erro exige acao em qualquer
; macro que use esta tela. O texto e o nivel sao os das duas naturezas do popup —
; erro exige acao, aviso so avisa — e o consumidor usa o nivel para decidir se
; pode fechar a remessa.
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
    recusas["remessa_conflitante"] := Map("nivel", Configuracao.NivelItemExigeAcao
        , "texto", Configuracao.TextoFfcvRemessaMotivoRemessaConflitante)
    recusas["tipo_diferente"] := Map("nivel", Configuracao.NivelItemExigeAcao
        , "texto", Configuracao.TextoFfcvRemessaMotivoTipoDiferente)

    if !recusas.Has(motivo)
        throw ValueError("Recusa fora do contrato da tela de manutencao de remessa: "
            DescreverValorRecusado(motivo), "RecusaDaConta", motivo)
    return recusas[motivo]
}

; Popup desconhecido e modal inesperado, e modal inesperado e fatal. As
; sete recusas conhecidas nao param o lote: elas viram resultado por conta, e
; quem escreve o item e o macro — a tela so diz o que o popup era.
ClassificarErroConta(modal) {
    caminhos := []
    chaves := []
    for chave, caminho in ImagensErroConta() {
        caminhos.Push(caminho)
        chaves.Push(chave)
    }

    indice := AguardarImagem(modal, caminhos, Configuracao.TimeoutControleMs)
    if (indice = 0) {
        caminhoPrint := SalvarCapturaDoPopup(modal, "ffcv_popup_desconhecido")
        throw ErroFatal("O FFCV recusou a conta com um aviso que não é um dos sete conhecidos: "
            chaves.Length " imagens verificadas."
            (caminhoPrint != "" ? " Print do popup: " caminhoPrint "." : ""), "ClassificarErroConta")
    }
    return chaves[indice]
}

DeveImprimirRelatorioDaRemessa(imprimir, suprimirImpressao, resultado) {
    if !imprimir
        return false
    return !(IsObject(suprimirImpressao) && suprimirImpressao(resultado))
}

; Fica em funcao propria para ser provada sem o MV: dentro de
; GarantirJanelaRemessa ela so roda com o FFCV aberto, e um defeito nela passava
; pelo gate inteiro.
ChegadaDaTelaRemessa(janela, controlesAntes) {
    return TelaRemessaPresente(janela)
        && (WinGetControlsHwnd(janela).Length != controlesAntes)
}

; O popup "Informações da Conta" é embarcado na tela do FFCV e não tem janela
; própria. O estado é reconhecido por imagem, e não por controle: o ClassNN do
; menu muda quando o popup abre (o "&1 - Inserir Conta" sai de Button10 e vai
; para Button12), então qualquer seletor por controle é medido contra uma tela
; que ainda não existe.
;
; A imagem está na tela desde que o popup abre e continua depois de escolhidos
; os dois dropdowns. É isso que faz o mesmo auxiliar valer para os quatro
; pontos que o consultam: abriu, continua aberto depois da conta aceita, e sumiu
; depois de Retorna.
;
; A imagem declara a região `area_maior` no `configuracao.json`: a busca fica
; entre x0 e x989, y33 e y253 do Client. O `ImageSearch` roda em
; `CoordMode Pixel, Client`, então a região parte do canto do Client e não da
; tela. A posição exata dessa imagem dentro do popup não foi medida.
PopupContaAberto(janela) {
    return AguardarImagem(janela, [CaminhoImagemFfcvRemessa("popup_aberto")]
        , 0) != 0
}

; A imagem popup_aberto permanece visivel enquanto a recusa esta sobreposta;
; depois de fechar a recusa, a tela continua pronta para a proxima conta.
RestaurarFocoRemessaFFCV(janela) {
    EsperarTelaPronta(() => TelaRemessaPresente(janela), janela
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutControleMs)
    return true
}

; O ClassNN do menu também muda com o popup; o rótulo identifica a tela nos
; dois estados sem depender do índice atribuído pelo MV.
TelaRemessaPresente(janela) {
    for classNN in [FFCV_REMESSA_BOTAO_SENTINELA, FFCV_REMESSA_BOTAO_INSERIR_POPUP] {
        try {
            if (StrCompare(ControlGetText(classNN, janela)
                , FFCV_REMESSA_BOTAO_INSERIR_TEXTO, false) = 0)
                return true
        } catch {
            continue
        }
    }
    return false
}

; A volta da tela depois do relatorio. Fica em funcao propria para ser provada:
; e a mesma razao de ChegadaDaTelaRemessa, so que aqui a prova e a assinatura
; e nao um botao.
TelaRemessaVoltou(janela, assinatura) {
    return AssinaturasIguais(
        AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"]), assinatura)
}

RepetirCliqueAteImagem(janela, acionar, caminhos, prazoMs) {
    inicio := A_TickCount
    Loop {
        VerificarParada()
        decorrido := (A_TickCount - inicio) & 0xFFFFFFFF
        if (decorrido >= prazoMs)
            return false

        acionar()
        decorrido := (A_TickCount - inicio) & 0xFFFFFFFF
        restante := prazoMs - decorrido
        if (restante < 0)
            restante := 0
        if AguardarImagem(janela, caminhos, Min(Configuracao.PollImagemMs, restante))
            return true
    }
}
