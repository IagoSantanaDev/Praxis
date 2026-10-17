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

; Segunda ramificacao da mesma tela: desvincular as contas de uma remessa e
; apagar a remessa que ficou vazia. E o que o macro de unir remessas chama antes
; de montar a remessa de destino — as contas nao saem da remessa, elas vem do
; relatorio (1.37).
;
; O roteiro nao mede popup de recusa neste caminho, entao nenhum caso conhecido
; se aplica aqui: erro de tela e modal inesperado seguem fatais (1.3).

DesvincularRemessa(convenio, competencia, remessa) {
    inicio := A_TickCount
    RegistrarInicioFluxo("Desvincular Remessa FFCV", "convenio=" convenio ", competencia=" competencia ", remessa=" remessa)
    ValidarDesvinculacao(convenio, competencia, remessa)

    janela := GarantirJanelaRemessa()
    HabilitarConsulta(janela)
    InformarConvenio(janela, convenio, competencia)
    ExecutarConsulta(janela)
    AvancarBloco(janela)
    SelecionarRemessaExistente(janela, remessa)

    DesvincularContasDaRemessa(janela)
    VoltarAoBlocoDaRemessa(janela)
    ExcluirRemessaVazia(janela)
    SalvarRemessa(janela)
    FecharTelaRemessa(janela)

    ; Quem chamou ja conhece o numero da remessa, e a tela nao produz nenhum
    ; outro dado: o que ela devolve e ter chegado ao fim sem erro.
    RegistrarFimFluxo("Desvincular Remessa FFCV", A_TickCount - inicio, "remessa=" remessa)
    return true
}

InserirContasNaRemessa(convenio, competencia, remessa, tipo, contas, imprimir) {
    inicio := A_TickCount
    RegistrarInicioFluxo("Inserir Contas na Remessa FFCV", "convenio=" convenio ", competencia=" competencia ", remessa=" (remessa = "" ? "<nova>" : remessa) ", tipo=" tipo ", contas=" contas.Length ", imprimir=" (imprimir ? "sim" : "nao"))
    ValidarInsercaoRemessa(convenio, competencia, remessa, tipo, contas, imprimir)

    janela := GarantirJanelaRemessa()
    campos := CamposDaRemessa(remessa, competencia)

    numeroRemessa := PrepararRemessa(janela, convenio, competencia, remessa, tipo, campos)

    assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])
    resultado := InserirContas(janela, contas, campos["conta"], tipo)

    FecharPopupConta(janela)
    VoltarParaTelaRemessa(janela, assinaturaAntes)
    SalvarRemessa(janela)

    ImprimirRelatorioDaRemessa(janela, imprimir)
    if imprimir
        VoltarParaTelaRemessa(janela, assinaturaAntes)

    FecharTelaRemessa(janela)

    resultado["remessa"] := numeroRemessa
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: insercao concluida em " (A_TickCount - inicio) " ms. aceitas=" resultado["aceitas"].Length ", recusadas=" resultado["recusadas"].Length ".")
    RegistrarFimFluxo("Inserir Contas na Remessa FFCV", A_TickCount - inicio, "remessa=" numeroRemessa ", aceitas=" resultado["aceitas"].Length ", recusadas=" resultado["recusadas"].Length)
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

; Imprimir e o unico desfecho desta tela. A entrega da remessa saiu daqui em
; 2026-10-14: o botao "Entregar Rem." nao e clicado e o fluxo de fechamento de
; remessa nao e chamado, entao as duas datas nao entram mais na entrada.
;
; O relatorio de atendimentos e o unico motivo para a tela abrir outra: o
; botao e acionado aqui porque o fluxo de impressao nao abre a tela (1.24), e o
; conteudo e dele.
ImprimirRelatorioDaRemessa(janela, imprimir) {
    if !imprimir
        return ""

    if !ClicarBotao(janela, FFCV_REMESSA_BOTAO_RELATORIO)
        throw ErroFatal("Não consegui abrir o relatório de atendimentos.", "ImprimirRelatorioDaRemessa")
    return ImprimirRelatorioAtendimentos()
}

; A volta da tela e esperada depois de duas coisas que tiram a manutencao de
; remessa do foco: o popup de conta e o relatorio de atendimentos. A prova e a
; assinatura, e nao um botao: o Button10 continua la o tempo todo, entao esperar
; por ele passaria no primeiro instante e o F10 ou o W329 iria para a janela
; errada. O passo traz a tela para a frente e espera estabilizar, que e o que o
; F10 e o fechamento precisam.
VoltarParaTelaRemessa(janela, assinatura) {
    EsperarTelaPronta(() => TelaRemessaVoltou(janela, assinatura)
        , janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    return true
}