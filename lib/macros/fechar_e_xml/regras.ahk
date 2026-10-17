; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Lista de remessas digitada pelo operador: separadas por vírgula, só dígitos,
; no mínimo o que o FFCV aceita consultar, e espaços e vazios não contam.
; Remessa repetida é recusada antes de tocar no MV.
ListaDeRemessasFecharEGerarXml(texto) {
    return ListaDeRemessas(
        texto, Configuracao.DigitosRemessaMin, ErroListaRemessasFecharEGerarXml)
}

ErroListaRemessasFecharEGerarXml(tipo, valor, minimo) {
    switch tipo {
        case "vazia":
            return ValueError("Informe ao menos uma remessa"
                , "ListaDeRemessasFecharEGerarXml", valor)
        case "invalida":
            return ValueError("Remessa deve conter somente digitos e no minimo "
                minimo " caracteres", "ListaDeRemessasFecharEGerarXml", valor)
        case "duplicada":
            return ValueError("A lista contem remessa duplicada"
                , "ListaDeRemessasFecharEGerarXml", valor)
        default:
            throw Error("Tipo de recusa desconhecido: " tipo
                , "ErroListaRemessasFecharEGerarXml", tipo)
    }
}
