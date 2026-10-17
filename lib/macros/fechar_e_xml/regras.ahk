; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Lista de remessas digitada pelo operador: separadas por vírgula, só dígitos,
; no mínimo o que o FFCV aceita consultar, e espaços e vazios não contam.
; Remessa repetida é recusada antes de tocar no MV.
ListaDeRemessasFecharEGerarXml(texto) {
    if (Type(texto) != "String") || (Trim(texto) = "")
        throw ValueError("Informe ao menos uma remessa", "ListaDeRemessasFecharEGerarXml", texto)

    remessas := []
    vistos := Map()
    for bruto in StrSplit(texto, ",") {
        remessa := Trim(bruto)
        if (remessa = "")
            continue
        if !DigitosValidos(remessa, Configuracao.DigitosRemessaMin)
            throw ValueError("Remessa deve conter somente digitos e no minimo "
                Configuracao.DigitosRemessaMin " caracteres"
                , "ListaDeRemessasFecharEGerarXml", remessa)
        if vistos.Has(remessa)
            throw ValueError("A lista contem remessa duplicada"
                , "ListaDeRemessasFecharEGerarXml", remessa)
        vistos[remessa] := true
        remessas.Push(remessa)
    }

    if !remessas.Length
        throw ValueError("Informe ao menos uma remessa", "ListaDeRemessasFecharEGerarXml", texto)
    return remessas
}
