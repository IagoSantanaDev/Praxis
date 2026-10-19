; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Formato de identificadores compartilhado entre validacao, log e telas do MV.

; So digitos, com minimo opcional. Nao existe unset em v2, entao minimo = 0
; significa "sem minimo" e nao "minimo zero".
DigitosValidos(valor, minimo := 0) {
    if !(valor is String) || !RegExMatch(valor, "^\d+$")
        return false
    return (minimo = 0) || (StrLen(valor) >= minimo)
}

IdMacroValido(id) {
    return Type(id) = "String" && RegExMatch(id, "^[A-Za-z0-9_-]+$")
}

; O mesmo formato e minimo valem nas telas e nos macros; o minimo e configurado
; uma vez porque uma remessa curta nao deve chegar ao MV.
RemessaValida(remessa) {
    return DigitosValidos(remessa, Configuracao.DigitosRemessaMin)
}

; A conta e o unico valor com minimo de digitos, porque o MV aceita o que
; receber. A regra nasceu na tela de baixa (baixa_documentos/auxiliares.ahk) e
; a tela de manutencao de remessa precisou dela: dois lugares com o mesmo nome e
; a mesma regra quebram o carregamento com "conflicts with an existing Func", e
; por isso mora aqui, com o resto do formato aceito.
ContaValida(conta) {
    return DigitosValidos(conta, Configuracao.DigitosContaMin)
}

; A data de entrega e a de vencimento nasceram na tela de fechamento de remessa e
; o macro de remessa por protocolo precisa conferir o par antes de dar baixa,
; porque data errada reprova depois de o MOV DOC ja ter sido mexido. Mora aqui
; pelo mesmo motivo de `ContaValida`: mesma regra, dois lugares, e cada um com o
; seu nome e a sua copia. Dia e mes impossiveis sao problema do MV, que recusa a
; data na tela; o que se valida aqui e so a forma.
DataFechamentoValida(data) {
    return (data is String) && RegExMatch(data, "^\d{2}/\d{2}/\d{4}$")
}

; Valida o par de datas de fechamento (formato dd/mm/aaaa). Mora aqui pelo mesmo
; motivo de `ContaValida` e `DataFechamentoValida`: a mesma regra em mais de um
; lugar quebrava o carregamento com "conflicts with an existing Func".
ValidarDatasFechamento(dataEntrega, dataVencimento) {
    if !DataFechamentoValida(dataEntrega)
        throw ValueError("A data de entrega deve vir como dd/mm/aaaa (recebido: "
            DescreverValorRecusado(dataEntrega) ")", "ValidarDatasFechamento", dataEntrega)
    if !DataFechamentoValida(dataVencimento)
        throw ValueError("A data de vencimento deve vir como dd/mm/aaaa (recebido: "
            DescreverValorRecusado(dataVencimento) ")", "ValidarDatasFechamento", dataVencimento)
    return true
}

; A política de erro vem do chamador; o parser fica independente de utilitarios.
ListaDeIdentificadores(texto, minimo, perfilErro) {
    if Type(texto) != "String" || Trim(texto) = ""
        throw perfilErro.Call("vazia", texto, minimo)

    identificadores := []
    vistas := Map()
    for bruto in StrSplit(texto, ",") {
        identificador := Trim(bruto)
        if (identificador = "")
            continue
        if !DigitosValidos(identificador, minimo)
            throw perfilErro.Call("invalida", identificador, minimo)
        if vistas.Has(identificador)
            throw perfilErro.Call("duplicada", identificador, minimo)
        vistas[identificador] := true
        identificadores.Push(identificador)
    }

    if !identificadores.Length
        throw perfilErro.Call("vazia", texto, minimo)
    return identificadores
}

ListaDeProtocolos(texto) {
    return ListaDeIdentificadores(texto, Configuracao.DigitosProtocoloMin, ErroListaProtocolos)
}

; O mesmo formato de `ListaDeProtocolos`: o minimo e o perfil de erro ficam
; aqui, e nao em cada macro. Havia uma funcao que so repassava os tres
; argumentos e tres wrappers de macro com corpo byte-identico; a decisao que os
; mantinha — preservar mensagem diferente por macro — foi supersedida pela 1.68,
; que deu a mesma mensagem, o mesmo `Error.What` e o mesmo `Error.Extra` aos
; tres macros. Os macros agora chamam esta funcao pelo nome.
ListaDeRemessas(texto) {
    return ListaDeIdentificadores(texto, Configuracao.DigitosRemessaMin, ErroListaRemessas)
}

; Os dois formatadores de recusa moram juntos e nao viram um so. A forma do
; switch e a mesma, mas os textos nao: o de remessa devolve o valor recusado na
; mensagem e escreve com acento, o de protocolo nao devolve e nao usa acento.
; Um formatador unico levaria tres textos por parametro para poupar seis linhas
; e ainda assim teria de decidir, a cada chamada, se o valor recusado entra.
;
; Este vivia em `utilitarios.ahk`, que e modulo de texto e erro Win32, com um
; unico consumidor — a `ListaDeRemessas` logo acima. Regra de dominio nao mora
; em utilitario.
ErroListaRemessas(tipo, valor, minimo) {
    recebido := DescreverValorRecusado(valor)
    switch tipo {
        case "vazia":
            mensagem := "Informe ao menos uma remessa (recebido: " recebido ")"
        case "invalida":
            mensagem := "Remessa deve conter somente dígitos e no mínimo " minimo " dígitos (recebido: " recebido ")"
        case "duplicada":
            mensagem := "A lista contém remessa repetida (recebido: " recebido ")"
        default:
            throw Error("Tipo de recusa desconhecido: " tipo, "ErroListaRemessas", tipo)
    }
    return ValueError(mensagem, "ListaDeRemessas", valor)
}

ErroListaProtocolos(tipo, valor, minimo) {
    switch tipo {
        case "vazia":
            mensagem := "Informe ao menos um protocolo"
        case "invalida":
            mensagem := "Protocolo deve conter somente digitos e no minimo " minimo " caracteres"
        case "duplicada":
            mensagem := "A lista contem protocolo duplicado"
        default:
            throw Error("Tipo de recusa desconhecido: " tipo, "ErroListaProtocolos", tipo)
    }
    return ValueError(mensagem, "ListaDeProtocolos", valor)
}
