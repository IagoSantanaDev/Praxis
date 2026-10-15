; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Regras que so servem ao macro de protocolacao de documentos: o que muda por
; tipo de envio, a leitura do .csv do relatorio e o agrupamento por remessa.
; As telas do envio e do relatorio nao conhecem nada disto.

; ─── O que muda por tipo ───────────────────────────────────────────────────
; Downs, rotulo, coluna da conta e coluna do convenio moram em
; lib\macros\relatorios_ffcv.ahk: sao do relatorio do MV, e o macro de unir
; remessas le o mesmo relatorio. O que e deste macro — o nome do arquivo
; gerado — continua aqui.
;
; A chave interna e a mesma que ENVIO_TIPO_ROTULOS usa na tela do envio; o texto
; do combo da tela continua la, e o texto que o operador ve no formulario
; continua no manifesto.

NomeArquivoProtocolacao() {
    return Map(
        "ambulatorial", "envio_ambulatorial",
        "hospitalar", "envio_hospitalar"
    )
}

; O nome do arquivo e o que separa os dois tipos no Documentos\Praxis: um macro
; nao pode sobrescrever o .csv do outro.
RegraProtocolacaoDocumentos(tipo) {
    relatorio := RegraDoTipoDeEnvio(tipo)
    nomes := NomeArquivoProtocolacao()

    return Map(
        "downs", relatorio["downs"],
        "rotulo", relatorio["rotulo"],
        "nome_arquivo", nomes[tipo],
        "coluna_conta", relatorio["coluna_conta"],
        "coluna_convenio", ConvenioDoRelatorio(relatorio)
    )
}

; O select entrega o texto da opcao; a chave interna e esse texto em minusculas,
; para que a letra e o texto do MV nunca atravessem o manifesto.
ChaveTipoProtocolacaoDocumentos(texto) {
    if Type(texto) != "String"
        throw ValueError("Tipo de envio inválido (recebido: "
            DescreverValorRecusado(texto) ")", "ChaveTipoProtocolacaoDocumentos", texto)

    chave := StrLower(Trim(texto))
    if !RelatoriosPorTipoDeEnvio().Has(chave)
        throw ValueError("Tipo de envio inválido (recebido: "
            DescreverValorRecusado(texto) ")", "ChaveTipoProtocolacaoDocumentos", texto)
    return chave
}

; ─── Entrada do operador ───────────────────────────────────────────────────

; A lista inteira e conferida antes de o FFCV ser tocado: remessa com letra
; viraria um filtro silencioso no relatorio, e remessa repetida faria a mesma
; remessa ser contada duas vezes. A ordem digitada e preservada porque e ela
; que decide a ordem dos grupos de envio.
ValidarListaRemessasProtocolacao(texto) {
    if Type(texto) != "String" || Trim(texto) = ""
        throw ValueError("Informe ao menos uma remessa (recebido: "
            DescreverValorRecusado(texto) ")", "ValidarListaRemessasProtocolacao", texto)

    remessas := []
    vistas := Map()
    for bruto in StrSplit(texto, ",") {
        remessa := Trim(bruto)
        if (remessa = "")
            continue
        if !RegExMatch(remessa, "^\d{6,}$")
            throw ValueError("Remessa deve conter somente dígitos e no mínimo 6 dígitos (recebido: "
                DescreverValorRecusado(remessa) ")", "ValidarListaRemessasProtocolacao", remessa)
        if vistas.Has(remessa)
            throw ValueError("A lista contém remessa repetida (recebido: "
                DescreverValorRecusado(remessa) ")", "ValidarListaRemessasProtocolacao", remessa)
        vistas[remessa] := true
        remessas.Push(remessa)
    }

    if !remessas.Length
        throw ValueError("Informe ao menos uma remessa (recebido: "
            DescreverValorRecusado(texto) ")", "ValidarListaRemessasProtocolacao", texto)
    return remessas
}

ValidarSetorProtocolacaoDocumentos(rotulo, valor) {
    if Type(valor) != "String" || !RegExMatch(Trim(valor), "^\d+$")
        throw ValueError(rotulo " inválido (recebido: "
            DescreverValorRecusado(valor) ")", "ValidarSetorProtocolacaoDocumentos", valor)
    return Trim(valor)
}

; ─── Agrupamento ───────────────────────────────────────────────────────────
; A ordem dos grupos e a ordem digitada, e nao a ordem do arquivo: o operador
; ve o que pediu na tela, na ordem em que pediu. Remessa do relatorio que ele
; nao informou volta como aviso, porque sumir do envio sem sinal e o modo de
; falhar que o MV tem.
AgruparContasPorRemessa(contasPorRemessa, remessas) {
    digitadas := Map()
    for remessa in remessas
        digitadas[remessa] := true

    grupos := []
    for remessa in remessas {
        grupos.Push(Map(
            "remessa", remessa,
            "contas", contasPorRemessa.Has(remessa) ? contasPorRemessa[remessa].Clone() : []
        ))
    }

    deixadas := []
    for remessa, contas in contasPorRemessa {
        if !digitadas.Has(remessa)
            deixadas.Push(Map("remessa", remessa, "quantidade", contas.Length))
    }
    return Map("grupos", grupos, "deixadas", deixadas)
}
