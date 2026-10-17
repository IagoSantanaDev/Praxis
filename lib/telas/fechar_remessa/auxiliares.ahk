; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

CaminhoImagemLogErro() {
    return ResolverCaminhoImagem([
        Configuracao.CaminhoImagemFechamentoLogErroSource,
        Configuracao.CaminhoImagemFechamentoLogErroDistribuicao
    ])
}

; Entrada recusada antes de o MV ser tocado. Data errada e fechamento errado,
; e o MV aceita o texto que receber sem devolver sinal.
ValidarFechamento(remessa, dataEntrega, dataVencimento) {
    ValidarDatasFechamento(dataEntrega, dataVencimento)
    if !RemessaValida(remessa)
        throw ValueError("Remessa inválida para o fechamento: use somente dígitos e no mínimo "
            Configuracao.DigitosRemessaMin " dígitos (recebido: "
            DescreverValorRecusado(remessa) ")", "ValidarFechamento", remessa)
    return true
}

ValidarDatasFechamento(dataEntrega, dataVencimento) {
    if !DataFechamentoValida(dataEntrega)
        throw ValueError("A data de entrega deve vir como dd/mm/aaaa (recebido: "
            DescreverValorRecusado(dataEntrega) ")", "ValidarDatasFechamento", dataEntrega)
    if !DataFechamentoValida(dataVencimento)
        throw ValueError("A data de vencimento deve vir como dd/mm/aaaa (recebido: "
            DescreverValorRecusado(dataVencimento) ")", "ValidarDatasFechamento", dataVencimento)
    return true
}

; Só o formato. Dia e mes impossiveis são problema do MV, que recusa a data na
; tela; o que o fluxo precisa é não levar texto livre para o campo.
; A regra em si mora em base/execucao/identificadores.ahk, ao lado de
; `ContaValida` e `RemessaValida`, porque o macro de remessa por protocolo
; tambem precisa dela.