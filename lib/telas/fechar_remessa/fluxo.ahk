; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Fluxo de tela do Fechamento de Remessa (Cadastro: Faturas e Remessas, no
; FFCV). Ele fecha a remessa, imprime o relatório de atendimentos e devolve o
; número da remessa. As duas datas são do macro, porque mudam por execução.
;
; Duas entradas, um núcleo só. A primeira abre a tela pelo atalho; a segunda
; espera que outro fluxo — o de inserir contas no FFCV — já a tenha aberto, e
; por isso não recebe a remessa: lê a que veio preenchida, ou não lê nada.

FecharRemessa(remessa, dataEntrega, dataVencimento) {
    ValidarFechamento(remessa, dataEntrega, dataVencimento)

    janela := GarantirModulo(MV_JANELA_FFCV, "FFCV"
        , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])

    AbrirTelaFechamento(janela)
    InformarRemessa(janela, remessa)
    FecharRemessaNaTela(janela, dataEntrega, dataVencimento)

    if !AguardarAssinatura(janela, assinaturaAntes, Configuracao.TimeoutTela)
        throw ErroFatal("O FFCV não voltou ao estado anterior ao fechamento da remessa.", "FecharRemessa")
    return remessa
}

FecharRemessaAberta(dataEntrega, dataVencimento, copiarRemessa := true) {
    ValidarDatasFechamento(dataEntrega, dataVencimento)

    janela := GarantirJanelaFechamento()
    ; Sem copiar, o campo Remessa não é lido: quem chamou já conhece o número,
    ; e o fluxo devolve "" para não inventar um.
    remessa := copiarRemessa ? CopiarRemessaExistente(janela) : ""
    FecharRemessaNaTela(janela, dataEntrega, dataVencimento)
    return remessa
}

; O caminho que as duas entradas compartilham. A impressão entra sem condição:
; o roteiro manda abrir Atendimentos da Remessa assim que o fechamento conclui,
; e a V2 também imprimia sempre.
FecharRemessaNaTela(janela, dataEntrega, dataVencimento) {
    InformarDatas(janela, dataEntrega, dataVencimento)
    MarcarSemFaturas(janela)
    ConfirmarEntrega(janela)
    AguardarConclusaoFechamento(janela)
    AbrirAtendimentos(janela)

    ; A confirmação da impressão e o aviso de andamento ausente são do fluxo de
    ; impressão, que já trata tela, instância de fundo e processo.
    ImprimirRelatorioAtendimentos()

    FecharTelaFechamento(janela)
    return true
}