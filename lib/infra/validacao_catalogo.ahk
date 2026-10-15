; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ValidarManifestoMacro(manifesto) {
    if !(manifesto is Map)
        throw ValueError("Manifesto de macro deve ser um Map", "ValidarManifestoMacro", manifesto)

    for campo in ["id", "nome", "categoria", "descricao", "parametros", "entrada"] {
        if !manifesto.Has(campo)
            throw ValueError("Manifesto sem campo " campo, "ValidarManifestoMacro", manifesto)
    }

    id := manifesto["id"]
    if !IdMacroValido(id)
        throw ValueError("Id de macro deve conter somente ASCII, letras, numeros, _ ou -", "ValidarManifestoMacro", id)
    for campo in ["nome", "categoria", "descricao"] {
        if (Type(manifesto[campo]) != "String")
            throw ValueError("Campo " campo " do manifesto deve ser texto", "ValidarManifestoMacro", id)
    }
    if manifesto.Has("registro") {
        registro := manifesto["registro"]
        if !(registro is Map)
            throw ValueError("Campo registro do manifesto deve ser um Map", "ValidarManifestoMacro", id)
        if registro.Has("cabeçalho") {
            cabecalho := registro["cabeçalho"]
            if (Type(cabecalho) != "String" || Trim(cabecalho) = ""
                || InStr(cabecalho, "`n") || InStr(cabecalho, "`r"))
                throw ValueError("Cabeçalho de registro deve ser texto nao vazio em uma linha", "ValidarManifestoMacro", id)
        }
    }
    if !(manifesto["parametros"] is Array)
        throw ValueError("Manifesto deve conter lista de parametros", "ValidarManifestoMacro", id)
    if !HasMethod(manifesto["entrada"])
        throw ValueError("Entrada do macro deve ser chamavel", "ValidarManifestoMacro", id)

    idsParametros := Map()
    for indice, parametro in manifesto["parametros"] {
        ValidarDefinicaoParametro(parametro, id, indice)
        idParametro := parametro["id"]
        if idsParametros.Has(idParametro)
            throw ValueError("Id de parametro duplicado no manifesto", "ValidarManifestoMacro", idParametro)
        idsParametros[idParametro] := parametro["tipo"]
    }

    ; Dependencia de checkbox so faz sentido entre campos do mesmo manifesto, e
    ; e aqui que a lista inteira esta disponivel. O mesmo vale para a relacao que
    ; so aponta para um campo: no fim das contas as duas sao a mesma chave com
    ; nomes diferentes, entao valem a mesma regra.
    for parametro in manifesto["parametros"] {
        for chave in ["so_quando_marcado", "ligado_quando"] {
            if !parametro.Has(chave)
                continue
            dependente := parametro[chave]
            if !idsParametros.Has(dependente)
                throw ValueError("Parametro " chave " aponta para campo inexistente: "
                    DescreverValorRecusado(dependente), "ValidarManifestoMacro", dependente)
            if dependente = parametro["id"]
                throw ValueError("Parametro " chave " aponta para ele mesmo", "ValidarManifestoMacro", dependente)
            if idsParametros[dependente] != Configuracao.TipoParametroCheckbox
                throw ValueError("Parametro " chave " so pode apontar para um checkbox; "
                    dependente " e do tipo " idsParametros[dependente], "ValidarManifestoMacro", dependente)
        }

        for chave in ["exige_quando", "desligado_quando"] {
            if !parametro.Has(chave)
                continue
            for dependente in parametro[chave] {
                if !idsParametros.Has(dependente)
                    throw ValueError("Parametro " chave " aponta para campo inexistente: "
                        DescreverValorRecusado(dependente), "ValidarManifestoMacro", dependente)
                if dependente = parametro["id"]
                    throw ValueError("Parametro " chave " aponta para ele mesmo", "ValidarManifestoMacro", dependente)
            }
        }
    }
}

ValidarDefinicaoParametro(parametro, macroId, indice) {
    if !(parametro is Map)
        throw ValueError("Parametro na posicao " indice " do macro " macroId " deve ser um Map", "ValidarDefinicaoParametro", indice)

    for campo in ["id", "tipo", "rotulo", "obrigatorio"] {
        if !parametro.Has(campo)
            throw ValueError("Parametro na posicao " indice " sem campo " campo, "ValidarDefinicaoParametro", macroId)
    }
    if (Type(parametro["id"]) != "String") || (parametro["id"] = "")
        throw ValueError("Id de parametro deve ser texto nao vazio", "ValidarDefinicaoParametro", macroId)
    if (Type(parametro["rotulo"]) != "String")
        throw ValueError("Rotulo de parametro deve ser texto", "ValidarDefinicaoParametro", parametro["id"])
    if !IsInteger(parametro["obrigatorio"]) || (parametro["obrigatorio"] != 0 && parametro["obrigatorio"] != 1)
        throw ValueError("Campo obrigatorio deve ser true ou false", "ValidarDefinicaoParametro", parametro["id"])

    tipo := parametro["tipo"]
    if (Type(tipo) != "String")
        throw ValueError("Tipo de parametro deve ser texto", "ValidarDefinicaoParametro", parametro["id"])
    if (tipo != Configuracao.TipoParametroNumeros
        && tipo != Configuracao.TipoParametroData
        && tipo != Configuracao.TipoParametroMes
        && tipo != Configuracao.TipoParametroSelect
        && tipo != Configuracao.TipoParametroCheckbox)
        throw ValueError("Tipo de parametro nao suportado", "ValidarDefinicaoParametro", tipo)
    if (tipo = Configuracao.TipoParametroCheckbox && parametro["obrigatorio"])
        throw ValueError("Checkbox nao pode ser obrigatorio", "ValidarDefinicaoParametro", parametro["id"])

    if parametro.Has("dica") && (Type(parametro["dica"]) != "String")
        throw ValueError("Dica de parametro deve ser texto", "ValidarDefinicaoParametro", parametro["id"])
    if parametro.Has("opcoes") && !(parametro["opcoes"] is Array)
        throw ValueError("Opcoes de parametro devem ser um Array", "ValidarDefinicaoParametro", parametro["id"])
    if (tipo = Configuracao.TipoParametroSelect) {
        if !parametro.Has("opcoes")
            throw ValueError("Parametro select sem lista de opcoes", "ValidarDefinicaoParametro", parametro["id"])
        for opcao in parametro["opcoes"] {
            if (Type(opcao) != "String")
                throw ValueError("Opcao de select deve ser texto", "ValidarDefinicaoParametro", parametro["id"])
        }
    }

    ; Dependencia de checkbox. O campo dependente nunca e obrigatorio: se fosse,
    ; bastaria desmarcar o checkbox para a execucao virar impossivel.
    if parametro.Has("mesma_linha")
        && !(IsInteger(parametro["mesma_linha"])
            && (parametro["mesma_linha"] = 0 || parametro["mesma_linha"] = 1))
        throw ValueError("Chave mesma_linha do parametro deve ser 0 ou 1", "ValidarDefinicaoParametro", parametro["id"])

    if parametro.Has("so_quando_marcado") {
        dependente := parametro["so_quando_marcado"]
        if (Type(dependente) != "String") || (Trim(dependente) = "")
            throw ValueError("Chave so_quando_marcado do parametro deve ser texto nao vazio", "ValidarDefinicaoParametro", parametro["id"])
        if parametro["obrigatorio"]
            throw ValueError("Parametro obrigatorio nao pode depender de outro campo: a execucao nunca seria possivel", "ValidarDefinicaoParametro", parametro["id"])
    }

    ; As relacoes que apontam para um campo por vez seguem o formato do
    ; so_quando_marcado; as que apontam para varios, como "qualquer um destes
    ; campos", sao lista de ids.
    for chave in ["ligado_quando"] {
        if !parametro.Has(chave)
            continue
        dependente := parametro[chave]
        if (Type(dependente) != "String") || (Trim(dependente) = "")
            throw ValueError("Chave " chave " do parametro deve ser texto nao vazio", "ValidarDefinicaoParametro", parametro["id"])
    }

    for chave in ["exige_quando", "desligado_quando"] {
        if !parametro.Has(chave)
            continue
        if !(parametro[chave] is Array) || !parametro[chave].Length
            throw ValueError("Chave " chave " do parametro deve ser lista nao vazia de ids", "ValidarDefinicaoParametro", parametro["id"])
        for dependente in parametro[chave]
            if (Type(dependente) != "String") || (Trim(dependente) = "")
                throw ValueError("Chave " chave " do parametro so aceita ids em texto", "ValidarDefinicaoParametro", parametro["id"])
    }

    ; Desligado por outro campo e o mesmo caso do so_quando_marcado: com o
    ; campo desligado a execucao nunca seria possivel.
    if parametro.Has("desligado_quando") && parametro["obrigatorio"]
        throw ValueError("Parametro obrigatorio nao pode depender de outro campo: a execucao nunca seria possivel", "ValidarDefinicaoParametro", parametro["id"])

    if parametro.Has("padrao") {
        padrao := parametro["padrao"]
        if (tipo = Configuracao.TipoParametroCheckbox) {
            if (Type(padrao) != "Integer" || (padrao != 0 && padrao != 1))
                throw ValueError("Padrao de checkbox deve ser inteiro 0 ou 1", "ValidarDefinicaoParametro", parametro["id"])
        } else {
            if (Type(padrao) != "String")
                throw ValueError("Padrao de parametro deve ser texto", "ValidarDefinicaoParametro", parametro["id"])
            if (tipo = Configuracao.TipoParametroNumeros
                || tipo = Configuracao.TipoParametroData
                || tipo = Configuracao.TipoParametroMes)
                ValidarValorParametro(parametro, padrao)
        }
    }
}

ValidarParametrosMacro(manifesto, parametros) {
    ValidarManifestoMacro(manifesto)
    if !(parametros is Map)
        throw ValueError("Parametros recebidos devem ser um Map", "ValidarParametrosMacro", manifesto["id"])

    definicoes := Map()
    for definicao in manifesto["parametros"]
        definicoes[definicao["id"]] := definicao

    for id, valor in parametros {
        if (Type(id) != "String") || !definicoes.Has(id)
            throw ValueError("Parametro nao declarado no manifesto", "ValidarParametrosMacro", id)
        if (Type(valor) != "String")
            throw ValueError("Valor de parametro deve ser texto", "ValidarParametrosMacro", id)
        ValidarValorParametro(definicoes[id], valor)
    }

    for id, definicao in definicoes {
        if definicao["obrigatorio"] && (!parametros.Has(id) || Trim(parametros[id]) = "")
            throw ValueError("Parametro obrigatorio ausente ou vazio", "ValidarParametrosMacro", id)
    }
    return true
}

ValidarValorParametro(definicao, valor) {
    id := definicao["id"]
    tipo := definicao["tipo"]
    if (valor = "" && tipo != Configuracao.TipoParametroCheckbox)
        return

    switch tipo {
        case Configuracao.TipoParametroNumeros:
            encontrouNumero := false
            for segmento in StrSplit(valor, ",") {
                numero := Trim(segmento)
                if (numero = "")
                    continue
                if !RegExMatch(numero, "^\d+$")
                    throw ValueError("Lista deve conter apenas numeros separados por virgula (ex.: 12345, 67890)", "ValidarValorParametro", id)
                encontrouNumero := true
            }
            if !encontrouNumero
                throw ValueError("Lista deve conter ao menos um numero", "ValidarValorParametro", id)
        case Configuracao.TipoParametroData:
            if !RegExMatch(valor, "^\d{4}-\d{2}-\d{2}$") || !IsTime(StrReplace(valor, "-", ""))
                throw ValueError("Data deve usar formato YYYY-MM-DD e ser valida", "ValidarValorParametro", id)
        case Configuracao.TipoParametroMes:
            if !RegExMatch(valor, "^\d{4}-\d{2}$")
                throw ValueError("Mes deve usar formato YYYY-MM (ex.: 2026-10)", "ValidarValorParametro", id)
            if (SubStr(valor, 6, 2) = "00" || SubStr(valor, 6, 2) > "12")
                throw ValueError("Mes invalido", "ValidarValorParametro", id)
        case Configuracao.TipoParametroSelect:
            for opcao in definicao["opcoes"] {
                if (valor = opcao)
                    return
            }
            throw ValueError("Opcao nao declarada para select", "ValidarValorParametro", id)
        case Configuracao.TipoParametroCheckbox:
            if (valor != "true" && valor != "false")
                throw ValueError("Checkbox deve ser textual true ou false", "ValidarValorParametro", id)
    }
}
