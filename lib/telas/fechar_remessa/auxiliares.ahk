; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

CaminhoImagemFechamento(tipo) {
    mensagem := "Imagem de fechamento desconhecida (recebido: " DescreverValorRecusado(tipo) ")"
    return CaminhoImagemConfigurada("fechamento", tipo
        , mensagem, "CaminhoImagemFechamento")
}

CaminhoImagemLogErro() {
    return CaminhoImagemFechamento("log_erro")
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

; ValidarDatasFechamento mora em base/execucao/identificadores.ahk (mesma regra,
; mais de um consumidor). Aqui ficou apenas o chamador ValidarFechamento.

; Só o formato. Dia e mes impossiveis são problema do MV, que recusa a data na
; tela; o que o fluxo precisa é não levar texto livre para o campo.
; A regra em si mora em base/execucao/identificadores.ahk, ao lado de
; `ContaValida` e `RemessaValida`, porque o macro de remessa por protocolo
; tambem precisa dela.