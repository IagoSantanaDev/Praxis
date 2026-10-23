; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
MontarCatalogo(manifestos := []) {
    if !(manifestos is Array)
        throw ValueError("Manifestos devem ser fornecidos em um Array", "MontarCatalogo", manifestos)

    catalogo := Map()
    for manifesto in manifestos {
        ValidarManifestoMacro(manifesto)
        id := manifesto["id"]
        if catalogo.Has(id)
            throw ValueError("Id de macro duplicado no catalogo", "MontarCatalogo", id)
        catalogo[id] := manifesto
    }
    return catalogo
}

CatalogoParaUI(catalogo) {
    if !(catalogo is Map)
        throw ValueError("Catalogo deve ser um Map", "CatalogoParaUI", catalogo)

    macros := []
    for id, manifesto in catalogo {
        ValidarManifestoMacro(manifesto)
        if (manifesto["id"] != id)
            throw ValueError("Chave do catalogo diverge do id do manifesto", "CatalogoParaUI", id)

        parametros := []
        for parametro in manifesto["parametros"] {
            parametroTela := Map()
            ; As chaves de relacao entre campos tambem entram: sem elas a tela
            ; recebe um formulario sem regra nenhuma e o operador digita num
            ; campo que o macro vai ignorar, sem sinal de que o campo morreu.
            for campo in ["id", "tipo", "rotulo", "obrigatorio", "opcoes", "dica", "padrao", "mesma_linha"
                , "so_quando_marcado", "exige_quando", "desligado_quando", "ligado_quando"
                , "so_quando_valor", "obrigatorio_quando_valor"] {
                if parametro.Has(campo) {
                    valor := parametro[campo]
                    if (campo = "opcoes")
                        valor := valor.Clone()
                    else if (campo = "mesma_linha")
                        valor := valor ? JSON.true : JSON.false
                    parametroTela[campo] := valor
                }
            }
            parametros.Push(parametroTela)
        }

        macroTela := Map(
            "id", manifesto["id"],
            "nome", manifesto["nome"],
            "categoria", manifesto["categoria"],
            "descricao", manifesto["descricao"],
            "parametros", parametros
        )
        ; Do metadado de registro sai so o cabecalho: e o mesmo texto que o log
        ; em arquivo grava acima dos itens (registro.ahk), e a tela o repete.
        cabecalho := CabecalhoRegistroMacro(manifesto)
        if cabecalho != ""
            macroTela["cabecalho"] := cabecalho
        principal := PrincipalRegistroMacro(manifesto)
        if principal != ""
            macroTela["principal"] := principal
        if manifesto.Has("exige_ao_menos_um")
            macroTela["exige_ao_menos_um"] := manifesto["exige_ao_menos_um"].Clone()
        macros.Push(macroTela)
    }
    return macros
}

PrepararEntradaValidadaMacro(manifesto, parametros) {
    ValidarParametrosMacro(manifesto, parametros)
    return manifesto["entrada"]
}
