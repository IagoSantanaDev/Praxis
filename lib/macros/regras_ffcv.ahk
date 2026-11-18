; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; O que os macros do FFCV usam igual: a entrada do operador que os dois pedem
; (remessa unica e o par de datas), o barramento do fechamento por aviso, a
; leitura dos itens por rotulo. Dois macros leem as mesmas regras do MV, e cada
; um com a sua copia seria duas verdades para a mesma tela.

; ─── Entrada do operador ───────────────────────────────────────────────────

; Vazio cria remessa nova; preenchido, so digitos e no minimo o que o FFCV
; aceita consultar.
ValidarRemessaUnica(texto) {
    if Type(texto) != "String" || Trim(texto) = ""
        return ""
    remessa := Trim(texto)
    if !DigitosValidos(remessa, Configuracao.DigitosRemessaMin)
        throw ValueError("A remessa deve conter somente digitos e no minimo "
            Configuracao.DigitosRemessaMin " caracteres"
            , "ValidarRemessaUnica", texto)
    return remessa
}

; A tela entrega a competencia no valor do input month, que e `AAAA-MM` — o
; navegador nao escreve `mm/aaaa`. A conversao e a ultima coisa que o macro faz
; com o campo, porque e assim que o campo da tela do FFCV espera. Aceitar
; `mm/aaaa` tambem deixa a chamada fora da tela funcionar.
ValidarCompetenciaRemessa(texto) {
    if Type(texto) != "String" || Trim(texto) = ""
        return ""

    competencia := Trim(texto)
    if RegExMatch(competencia, "^\d{2}/\d{4}$")
        return competencia

    if RegExMatch(competencia, "^\d{4}-\d{2}$")
        return SubStr(competencia, 6, 2) "/" SubStr(competencia, 1, 4)

    throw ValueError("A competencia deve vir como mm/aaaa (recebido: "
        DescreverValorRecusado(texto) ")", "ValidarCompetenciaRemessa", texto)
}

; As duas datas sao o par do fechamento: uma sem a outra nao fecha remessa
; nenhuma. A tela ja recusa o par pela metade, mas so depois de o trabalho ter
; comecado, e por isso o macro confere antes de mexer no FFCV.
ValidarDatasDoMacro(entrega, vencimento) {
    temEntrega := Type(entrega) = "String" && (Trim(entrega) != "")
    temVencimento := Type(vencimento) = "String" && (Trim(vencimento) != "")

    if !temEntrega && !temVencimento
        return Map("fechar", false, "entrega", "", "vencimento", "")

    if !(temEntrega && temVencimento)
        throw ValueError("Data de entrega e data de vencimento andam juntas: "
            . "informe as duas ou nenhuma", "ValidarDatasDoMacro", temEntrega ? entrega : vencimento)

    entrega := Trim(entrega)
    vencimento := Trim(vencimento)
    entrega := DataDoFormularioParaFechamento(entrega)
    vencimento := DataDoFormularioParaFechamento(vencimento)
    ValidarDatasFechamento(entrega, vencimento)

    return Map("fechar", true, "entrega", entrega, "vencimento", vencimento)
}

; O input[type=date] da interface entrega AAAA-MM-DD; o campo Edit1 do MV
; recebe dd/MM/aaaa. Chamadores fora da interface ainda podem usar dd/MM/aaaa.
DataDoFormularioParaFechamento(data) {
    if RegExMatch(data, "^\d{4}-\d{2}-\d{2}$")
        return SubStr(data, 9, 2) "/" SubStr(data, 6, 2) "/" SubStr(data, 1, 4)
    return data
}

; ─── Itens, rotulo e categoria ─────────────────────────────────────────────
; O rotulo e a chave de tudo: e ele que separa os itens de uma remessa dos itens
; das outras, sem a tela e sem o macro saberem nada uma da outra.

RotuloDaRemessa(remessa, origens) {
    return (remessa ? remessa : "—") " | " JoinTextos(origens, ", ")
}

ItensDoRotulo(rotulo) {
    itens := []
    for item in ItensAcumulados() {
        if item["rotulo"] = rotulo
            itens.Push(item)
    }
    return itens
}

; Aviso e conta que exige acao barram o fechamento e o XML: os dois motivos sao
; os mesmos nos dois macros — XML de remessa incompleta desvia o rastreio do
; hospital, e o fechamento entrega o conjunto incompleto.
RemessaBarrada(itens) {
    for item in itens {
        ; So o que exige acao bloqueia: aviso informa e deixa o operador decidir.
        ; Contas de outro convenio e devolvidas sao avisos, nao bloqueadores, e
        ; a recusa da tela (conta aberta, fora do filtro, outra remessa) e
        ; exige_acao. Avisos de salvamento e de remessa poupada tambem nao
        ; bloqueiam por este caminho.
        if (item["nivel"] = Configuracao.NivelItemExigeAcao)
            return true
    }
    return false
}

; ─── Textos ───────────────────────────────────────────────────────────────
; O texto entra por parametro e as trocas sao pares {variacao, valor} na ordem em
; que aparecem no texto: um lugar so para N marcadores, e a guarda de par impar
; acusa erro de digitacao na lista.
; A ideia original era que `StrReplace` reescreve a fonte e por isso recusaria
; propriedade de classe e expressao aninhada. **Isso e falso**, medido em
; AutoHotkey v2.0.30 com `vendor/AutoHotkey64.exe`: passar `Configuracao.X` e
; aninhar `StrReplace(StrReplace(...))` funcionam. A forma por parametro ficou
; por legibilidade e por caber as duas trocas num argumento so; o que a medicao
; refuta e o motivo declarado, nao a escolha.
TextoDaRemessa(texto, pares) {
    if Mod(pares.Length, 2)
        throw ValueError("Os pares de {marcador} precisam vir em dupla: "
            DescreverValorRecusado(pares), "TextoDaRemessa", pares)
    indice := 1
    while (indice <= pares.Length) {
        texto := StrReplace(texto, pares[indice], pares[indice + 1])
        indice += 2
    }
    return texto
}

; Indice remessa -> fato de erro/regeracao. Montado uma vez a partir do lote, o
; conversor nao varre o diario por remessa. Fato sem remessa e ignorado, como
; antes.
IndiceXmlTiss(fatos) {
    if !(fatos is Array)
        throw ValueError("Fatos do XML devem ser lista", "IndiceXmlTiss", fatos)
    indice := Map("erro", Map(), "regerar", Map(), "sem_registros", Map())
    for fato in fatos {
        tipo := fato["tipo"]
        if ((tipo = "tiss_log_erro" || tipo = "tiss_regerar_lotes"
            || tipo = "tiss_sem_registros")
            && fato.Has("remessa") && fato["remessa"] != "") {
            chave := "sem_registros"
            if (tipo = "tiss_log_erro")
                chave := "erro"
            else if (tipo = "tiss_regerar_lotes")
                chave := "regerar"
            indice[chave][fato["remessa"]] := true
        }
    }
    return indice
}

AdicionarAvisoTissSemRegistros(rotulo, cancelarXml := false) {
    mensagem := cancelarXml
        ? Configuracao.TextoRemessaXmlNaoCanceladoSemRegistros
        : Configuracao.TextoRemessaXmlSemRegistros
    for item in ItensDoRotulo(rotulo) {
        if (item["nivel"] = Configuracao.NivelItemAviso && item["mensagem"] = mensagem)
            return false
    }
    AdicionarItem(Configuracao.NivelItemAviso, rotulo, mensagem)
    return true
}

AdicionarResultadoXmlTiss(remessa, rotulo, caminho, fatos, cancelarXml := false) {
    indice := IndiceXmlTiss(fatos)
    temErro := indice["erro"].Has(remessa)
    temRegerar := indice["regerar"].Has(remessa)
    if indice["sem_registros"].Has(remessa) {
        AdicionarAvisoTissSemRegistros(rotulo, cancelarXml)
        return
    }

    if (temErro && temRegerar)
        AdicionarItem(Configuracao.NivelItemExigeAcao, rotulo
            , TextoDaRemessa(Configuracao.TextoRemessaXmlErroMvRegerado
                , ["{caminho}", caminho]))
    else if temErro
        AdicionarItem(Configuracao.NivelItemExigeAcao, rotulo
            , TextoDaRemessa(Configuracao.TextoRemessaXmlErroMv
                , ["{caminho}", caminho]))
    else if temRegerar
        AdicionarItem(Configuracao.NivelItemAviso, rotulo
            , TextoDaRemessa(Configuracao.TextoRemessaXmlRegerado
                , ["{caminho}", caminho]))
    else
        AdicionarItem(Configuracao.NivelItemInformativo, rotulo
            , TextoDaRemessa(Configuracao.TextoRemessaXmlGerado, ["{caminho}", caminho]))
}
