; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Fluxo de tela da Manutencao de Remessa (FFCV). Ele abre a tela, escolhe a
; remessa existente ou cria uma nova, insere as contas, e no fim imprime o
; relatorio de atendimentos ou fecha a entrega — e devolve o numero da remessa
; com o resultado de cada conta.
;
; Tudo que muda por execucao e parametro: o macro e quem conhece a operacao, o
; dia e a competencia. Nenhum item de resultado sai daqui: a tela classifica a
; recusa e devolve, e quem decide o nivel do item e o macro (1.32).
;
; Nao ha nada opcional. Erro de tela, popup de recusa desconhecido, conta em
; estado incerto e remessa que nao fecha sao fatais (1.3).

InserirContasNaRemessa(convenio, competencia, remessa, tipo, contas, imprimir
    , dataEntrega, dataVencimento) {
    ValidarInsercaoRemessa(convenio, competencia, remessa, tipo, contas, imprimir
        , dataEntrega, dataVencimento)

    janela := GarantirJanelaRemessa()
    campos := CamposDaRemessa(remessa, competencia)

    numeroRemessa := PrepararRemessa(janela, convenio, competencia, remessa, tipo, campos)
    resultado := InserirContas(janela, contas, campos["conta"], tipo)

    FecharPopupConta(janela)
    SalvarRemessa(janela)
    PosEnvioDaRemessa(janela, imprimir, dataEntrega, dataVencimento)
    VoltarParaTelaRemessa(janela)
    FecharTelaRemessa(janela)

    resultado["remessa"] := numeroRemessa
    return resultado
}

; Dois caminhos, uma saida: o numero da remessa. Quando o macro mandou o numero,
; ele volta sem ser lido da tela — quem chamou ja o conhece.
PrepararRemessa(janela, convenio, competencia, remessa, tipo, campos) {
    HabilitarConsulta(janela)
    InformarConvenio(janela, convenio, competencia)
    ExecutarConsulta(janela)
    AvancarBloco(janela)

    if (remessa != "") {
        SelecionarRemessaExistente(janela, remessa)
        return remessa
    }

    CriarRemessaNova(janela, tipo, campos)
    return CopiarNumeroRemessa(janela)
}

; O popup de conta fica aberto durante o lote, como a V2 fazia
; (remessa_protocolo.ahk:117,983): reabrir por conta custaria um clique e um
; carregamento, e o roteiro tambem mantem o popup.
InserirContas(janela, contas, campo, tipo) {
    AbrirPopupConta(janela)
    ConfigurarPopupConta(janela, tipo)

    aceitas := []
    recusadas := []
    for conta in contas {
        desfecho := InserirContaComReenvio(janela, conta, campo)
        if (desfecho["status"] = "aceita") {
            aceitas.Push(conta)
            continue
        }
        recusadas.Push(Map("conta", conta, "motivo", desfecho["motivo"]))
    }

    return Map("aceitas", aceitas, "recusadas", recusadas)
}

; "Campo Obrigatorio - Preencha o Campo Conta" nao e recusa do MV: o Button2 foi
; clicado antes do texto chegar. O roteiro fecha o popup e reenvia a conta
; (Para fluxo de ffcv.txt:160). Estourado o reenvio o lote para, porque nesse
; ponto nenhuma conta entrou na remessa e seguir adiante entregaria remessa
; incompleta sem ninguem ver.
InserirContaComReenvio(janela, conta, campo) {
    reenvios := 0
    Loop {
        desfecho := EnviarContaRemessa(janela, conta, campo)
        if (desfecho["status"] = "aceita")
            return desfecho

        FecharRecusaDaConta()
        AguardarPopupConta(janela)

        if (desfecho["motivo"] != "campo_vazio")
            return desfecho
        if (reenvios >= FFCV_REMESSA_REENVIO_CAMPO_VAZIO)
            throw ErroFatal("A conta " conta " esvaziou o campo sem ser aceita "
                FFCV_REMESSA_REENVIO_CAMPO_VAZIO " vez(es).", "InserirContaComReenvio")

        reenvios++
    }
}

FecharRecusaDaConta() {
    if !ModalAberto()
        return true
    if !ClicarBotao(MV_MODAL_FORMS, MV_MODAL_BOTAO_OK)
        throw ErroFatal("Não consegui clicar no OK da recusa de conta.", "FecharRecusaDaConta")
    if !Aguardar(() => !ModalAberto(), Configuracao.TimeoutControle)
        throw ErroFatal("A recusa de conta não fechou.", "FecharRecusaDaConta")
    return true
}

; Depois da recusa o popup de conta volta, e e ele que libera a proxima conta
; (remessa_protocolo.ahk:838).
AguardarPopupConta(janela) {
    if !Aguardar(() => PopupContaAberto(janela), Configuracao.TimeoutControle)
        throw ErroFatal("O popup de conta não voltou depois da recusa.", "AguardarPopupConta")
    return true
}

; O relatorio de atendimentos e a entrega sao caminhos alternativos, e quem
; escolhe e o macro pelos parametros. Os dois botoes abrem outra tela, e quem
; cuida do conteudo delas e o fluxo correspondente.
PosEnvioDaRemessa(janela, imprimir, dataEntrega, dataVencimento) {
    if (dataEntrega != "") {
        if !ClicarBotao(janela, FFCV_REMESSA_BOTAO_ENTREGAR)
            throw ErroFatal("Não consegui acionar Entregar Remessa.", "PosEnvioDaRemessa")
        ; A tela de fechamento ja foi aberta pelo botao, entao a entrada que
        ; espera a tela aberta e a que cabe (1.33).
        return FecharRemessaAberta(dataEntrega, dataVencimento)
    }

    if imprimir {
        if !ClicarBotao(janela, FFCV_REMESSA_BOTAO_RELATORIO)
            throw ErroFatal("Não consegui abrir o relatório de atendimentos.", "PosEnvioDaRemessa")
        return ImprimirRelatorioAtendimentos()
    }

    return ""
}

; Imprimir e fechar remessa abrem outra tela e a devolvem. A manutencao de
; remessa tem que estar de volta antes do FecharTelaRemessa, senao o clique de
; fechamento vai para a janela errada. O sinal e o mesmo do passo de chegada,
; o botao "Inserir Conta", que so existe nesta tela.
VoltarParaTelaRemessa(janela) {
    if !Aguardar(() => TelaRemessaPresente(janela), Configuracao.TimeoutTela)
        throw ErroFatal("A manutenção de remessa não voltou depois do relatório ou do fechamento.", "VoltarParaTelaRemessa")
    return true
}