; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Devolve verdadeiro quando a impressão foi confirmada (a janela de andamento
; apareceu e o processo dela morreu) e falso quando nada pôde ser confirmado,
; o que já virou item de aviso.
ImprimirRelatorioAtendimentos() {
    janela := GarantirJanelaRelatorio()
    DescartarRelatoriosDeFundo()
    AcionarImpressao(janela)

    hwndAndamento := EsperarJanelaAndamento(Configuracao.TimeoutTela)
    if !hwndAndamento {
        AvisarAndamentoAusente(Configuracao.TimeoutTela)
        return false
    }

    pid := WinGetPID(hwndAndamento)
    AguardarFechamentoAndamento()
    if !pid
        throw ErroFatal("Não consegui identificar o processo que executa a impressão.", "ImprimirRelatorioAtendimentos")
    AguardarProcessoEncerrar(pid)
    return true
}