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
        if registro.Has("principal") {
            principal := registro["principal"]
            if (Type(principal) != "String" || Trim(principal) = ""
                || InStr(principal, "`n") || InStr(principal, "`r"))
                throw ValueError("Principal de registro deve ser texto nao vazio em uma linha", "ValidarManifestoMacro", id)
        }
    }
    if !(manifesto["parametros"] is Array)
        throw ValueError("Manifesto deve conter lista de parametros", "ValidarManifestoMacro", id)
    if !HasMethod(manifesto["entrada"])
        throw ValueError("Entrada do macro deve ser chamavel", "ValidarManifestoMacro", id)

    idsParametros := Map()
    parametrosPorId := Map()
    for indice, parametro in manifesto["parametros"] {
        ValidarDefinicaoParametro(parametro, id, indice)
        idParametro := parametro["id"]
        if idsParametros.Has(idParametro)
            throw ValueError("Id de parametro duplicado no manifesto", "ValidarManifestoMacro", idParametro)
        idsParametros[idParametro] := parametro["tipo"]
        parametrosPorId[idParametro] := parametro
    }

    ; Grupo de checkboxes em que pelo menos um precisa estar marcado. A regra e
    ; macro-level porque nao e uma relacao entre dois campos, e sim do pedido.
    if manifesto.Has("exige_ao_menos_um") {
        grupo := manifesto["exige_ao_menos_um"]
        if !(grupo is Array) || grupo.Length < 2
            throw ValueError("exige_ao_menos_um deve ser lista com ao menos dois ids"
                , "ValidarManifestoMacro", id)
        vistos := Map()
        for idGrupo in grupo {
            if (Type(idGrupo) != "String") || Trim(idGrupo) = ""
                throw ValueError("exige_ao_menos_um so aceita ids em texto nao vazio"
                    , "ValidarManifestoMacro", id)
            if vistos.Has(idGrupo)
                throw ValueError("exige_ao_menos_um repete o id: " idGrupo
                    , "ValidarManifestoMacro", idGrupo)
            vistos[idGrupo] := true
            if !idsParametros.Has(idGrupo)
                throw ValueError("exige_ao_menos_um aponta para campo inexistente: "
                    DescreverValorRecusado(idGrupo), "ValidarManifestoMacro", idGrupo)
            if idsParametros[idGrupo] != Configuracao.TipoParametroCheckbox
                throw ValueError("exige_ao_menos_um so pode apontar para checkbox; "
                    idGrupo " e do tipo " idsParametros[idGrupo], "ValidarManifestoMacro", idGrupo)
        }
    }

    ; Dependencia de checkbox so faz sentido entre campos do mesmo manifesto, e
    ; e aqui que a lista inteira esta disponivel. `so_quando_marcado` habilita
    ; um campo de valor a partir de um checkbox regente; `ligado_quando` marca e
    ; trava um checkbox dependente quando qualquer regente da lista esta
    ; preenchido, e o regente pode ser de qualquer tipo.
    for parametro in manifesto["parametros"] {
        if parametro.Has("so_quando_marcado") {
            regente := parametro["so_quando_marcado"]
            if !idsParametros.Has(regente)
                throw ValueError("Parametro so_quando_marcado aponta para campo inexistente: "
                    DescreverValorRecusado(regente), "ValidarManifestoMacro", regente)
            if regente = parametro["id"]
                throw ValueError("Parametro so_quando_marcado aponta para ele mesmo", "ValidarManifestoMacro", regente)
            if idsParametros[regente] != Configuracao.TipoParametroCheckbox
                throw ValueError("Parametro so_quando_marcado so pode apontar para um checkbox; "
                    regente " e do tipo " idsParametros[regente], "ValidarManifestoMacro", regente)
            if (parametro["tipo"] = Configuracao.TipoParametroCheckbox)
                throw ValueError("Checkbox nao pode usar so_quando_marcado; use ligado_quando"
                    , "ValidarManifestoMacro", parametro["id"])
        }

        if parametro.Has("ligado_quando") {
            for regente in parametro["ligado_quando"] {
                if !idsParametros.Has(regente)
                    throw ValueError("Parametro ligado_quando aponta para campo inexistente: "
                        DescreverValorRecusado(regente), "ValidarManifestoMacro", regente)
                if regente = parametro["id"]
                    throw ValueError("Parametro ligado_quando aponta para ele mesmo", "ValidarManifestoMacro", regente)
            }
            ; So o dependente precisa ser checkbox: a tela marca e desabilita o
            ; dependente, e um campo de valor travado nasceria vazio e impossivel
            ; de preencher. O regente e apenas lido.
            if (parametro["tipo"] != Configuracao.TipoParametroCheckbox)
                throw ValueError("Parametro ligado_quando so pode existir em um checkbox; "
                    parametro["id"] " e do tipo " parametro["tipo"], "ValidarManifestoMacro", parametro["id"])
        }

        ; As relacoes por valor carregam o id e o texto da opcao no mesmo
        ; texto, separados por dois-pontos: "tipo:Internamento". As duas
        ; conferencias sao obrigatorias. Sem a de select, a chave aponta para
        ; um campo de texto e compara com o valor dele, que e digitado; sem a
        ; de opção, o texto digitado nao existe no combo e o campo nunca
        ; habilita. Nenhum dos dois aparece em execucao sem defeito visivel.
        for chave in ["so_quando_valor", "obrigatorio_quando_valor"] {
            if !parametro.Has(chave)
                continue
            relacao := parametro[chave]
            if (Type(relacao) != "String") || !InStr(relacao, ":")
                throw ValueError("Chave " chave " do parametro deve ser texto no formato id:valor"
                    , "ValidarManifestoMacro", parametro["id"])
            posicao := InStr(relacao, ":")
            dependente := SubStr(relacao, 1, posicao - 1)
            valor := SubStr(relacao, posicao + 1)
            if (dependente = "")
                throw ValueError("Chave " chave " do parametro nao nomeia o campo governante"
                    , "ValidarManifestoMacro", parametro["id"])
            if (Trim(valor) = "")
                throw ValueError("Chave " chave " do parametro nao nomeia o valor comparado"
                    , "ValidarManifestoMacro", parametro["id"])
            if !idsParametros.Has(dependente)
                throw ValueError("Parametro " chave " aponta para campo inexistente: "
                    DescreverValorRecusado(dependente), "ValidarManifestoMacro", dependente)
            if dependente = parametro["id"]
                throw ValueError("Parametro " chave " aponta para ele mesmo", "ValidarManifestoMacro", dependente)
            if idsParametros[dependente] != Configuracao.TipoParametroSelect
                throw ValueError("Parametro " chave " so pode apontar para um select; "
                    dependente " e do tipo " idsParametros[dependente]
                    , "ValidarManifestoMacro", dependente)
            if !ParametroTemOpcao(parametrosPorId[dependente], valor)
                throw ValueError("Parametro " chave " usa o valor "
                    DescreverValorRecusado(valor) ", que nao e opção de " dependente
                    , "ValidarManifestoMacro", parametro["id"])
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
            ; `desligado_quando` desliga um campo de valor; num checkbox ele nao
            ; tem leitura, porque o estado marcado/desmarcado ja e o valor.
            if (chave = "desligado_quando"
                && parametro["tipo"] = Configuracao.TipoParametroCheckbox)
                throw ValueError("Checkbox nao pode usar desligado_quando; use ligado_quando"
                    , "ValidarManifestoMacro", parametro["id"])
        }
    }
}

; Opção que o select de fato oferece. A conferencia mora aqui porque e a mesma
; que a tela faz, e as duas tem de reprovar os mesmos manifestos: um deles
; aceitando o que o outro recusa e divergencia que so aparece em execucao.
ParametroTemOpcao(parametro, valor) {
    if !parametro.Has("opcoes") || !(parametro["opcoes"] is Array)
        return false
    for opcao in parametro["opcoes"]
        if (opcao = valor)
            return true
    return false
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

    ; As relacoes que apontam para varios campos sao lista de ids.
    for chave in ["ligado_quando", "exige_quando", "desligado_quando"] {
        if !parametro.Has(chave)
            continue
        if !(parametro[chave] is Array) || !parametro[chave].Length
            throw ValueError("Chave " chave " do parametro deve ser lista nao vazia de ids", "ValidarDefinicaoParametro", parametro["id"])
        for dependente in parametro[chave]
            if (Type(dependente) != "String") || (Trim(dependente) = "")
                throw ValueError("Chave " chave " do parametro so aceita ids em texto", "ValidarDefinicaoParametro", parametro["id"])
    }

    ; `desligado_quando` desliga o campo quando o checkbox indicado esta marcado.
    ; Se o campo for obrigatorio, a execucao so e possivel com o checkbox
    ; desmarcado; com ele marcado o campo vai vazio e o macro precisa saber
    ; ignorar o valor (caso do modo arquivo do unir_remessas). A validacao
    ; generica nao pode presumir impossibilidade aqui, entao a checagem foi
    ; removida para esse tipo de relacao.

    ; O mesmo para o so_quando_valor: com o select em outro valor o campo fica
    ; desligado e vazio. Quem precisa de obrigatoriedade por valor declara
    ; obrigatorio_quando_valor, que a tela confere no clique.
    if parametro.Has("so_quando_valor") && parametro["obrigatorio"]
        throw ValueError("Parametro obrigatorio nao pode depender do valor de outro campo: a execucao nunca seria possivel", "ValidarDefinicaoParametro", parametro["id"])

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
        if !definicao["obrigatorio"]
            continue
        if parametros.Has(id) && Trim(parametros[id]) != ""
            continue
        ; Campo desligado por relacao nao e obrigatorio neste pedido: a tela
        ; limpou o valor e o macro sabe ignorar. Quem exige o valor e a regra
        ; do pedido, aqui.
        if CampoDesligadoNoPedido(definicoes, parametros, definicao)
            continue
        throw ValueError("Parametro obrigatorio ausente ou vazio", "ValidarParametrosMacro", id)
    }

    if manifesto.Has("exige_ao_menos_um") {
        marcado := false
        rotulos := []
        for idGrupo in manifesto["exige_ao_menos_um"] {
            rotulos.Push(definicoes[idGrupo]["rotulo"])
            if (parametros.Has(idGrupo) && parametros[idGrupo] = "true")
                marcado := true
        }
        if !marcado
            throw ValueError("Marque ao menos um destes campos: "
                JoinTextos(rotulos, ", ") ".", "ValidarParametrosMacro", manifesto["id"])
    }
    return true
}

; O campo foi desligado pela tela neste pedido quando algum dos campos apontados
; por `desligado_quando` esta preenchido. A tela usa a mesma regra: checkbox
; marcado conta, os outros so com texto. O valor do campo desligado chega
; vazio, e por isso ele nao pode ser exigido.
CampoDesligadoNoPedido(definicoes, parametros, definicao) {
    if !definicao.Has("desligado_quando")
        return false
    for dependente in definicao["desligado_quando"] {
        if !definicoes.Has(dependente) || !parametros.Has(dependente)
            continue
        if definicoes[dependente]["tipo"] = Configuracao.TipoParametroCheckbox {
            if (parametros[dependente] = "true")
                return true
        } else if Trim(parametros[dependente]) != ""
            return true
    }
    return false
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
