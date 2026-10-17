; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Fluxo de tela do Fechamento de Remessa (Cadastro: Faturas e Remessas, no
; FFCV). Ele fecha a remessa, imprime o relatório de atendimentos e devolve o
; número da remessa. As duas datas são do macro, porque mudam por execução.
;
; Uma entrada só: o fluxo abre a tela pelo atalho e escreve a remessa. A
; entrada que esperava outro fluxo ter aberto a tela saiu em 2026-10-14 — a
; Manutenção de Remessa parou de entregar a remessa aqui, e não sobrou quem
; consumisse a tela já aberta.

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

; O caminho da entrada, passo a passo. O que muda por execução — as duas datas —
; vem do macro. A impressão entra sem condição: o roteiro manda abrir Atendimentos
; da Remessa assim que o fechamento conclui, e a V2 também imprimia sempre.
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