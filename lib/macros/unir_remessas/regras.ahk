; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Regras que so servem ao macro de unir remessas: como o operador digita a
; lista de remessas, como o rotulo do tipo vira a chave que a tela do FFCV
; entende, e de onde vem o convenio de cada remessa.
;
; O relatorio do FFCV e lido por lib\macros\relatorios_ffcv.ahk, que e de quem
; le o relatorio e nao deste macro; o nome do arquivo gerado e deste macro,
; porque um nao pode sobrescrever o .csv do outro (1.37).

; ─── O tipo de conta ──────────────────────────────────────────────────────
; O rotulo e o que o operador le no formulario; a chave e a que a tela do FFCV
; valida e converte em codigo e em rotulo do combo. Os dois pares sao os da
; tela, em FFCV_REMESSA_TIPO_CODIGO, e o rotulo do formulario nao pode ser o
; rotulo do combo ("Hospitalar" x "Internamento").

RotulosTipoContaUnir() {
    return Map(
        "ambulatorio", "Ambulatório",
        "emergencia", "Emergência",
        "internamento", "Internamento"
    )
}

ChaveTipoContaUnir(rotulo) {
    rotulos := RotulosTipoContaUnir()
    if (rotulo is String) {
        for chave, texto in rotulos {
            if (texto = rotulo)
                return chave
        }
    }
    throw ValueError("Tipo de conta fora do contrato: " DescreverValorRecusado(rotulo)
        , "ChaveTipoContaUnir", rotulo)
}

RegraUnirRemessas(tipoConta) {
    relatorio := RelatorioDoTipoDeConta(tipoConta)
    nomes := NomeArquivoUnir()
    return Map(
        "downs", relatorio["downs"],
        "rotulo", relatorio["rotulo"],
        "nome_arquivo", nomes[tipoConta],
        "coluna_conta", relatorio["coluna_conta"],
        "coluna_convenio", ConvenioDoRelatorio(relatorio)
    )
}

; O arquivo e por tipo de conta, nao por tipo de relatorio: ambulatorio e
; emergencia leem o mesmo relatorio mas podem rodar no mesmo dia, e o segundo
; sobrescreveria o .csv do primeiro se o nome fosse so "ambulatorial".
NomeArquivoUnir() {
    return Map(
        "ambulatorio", "unir_remessas_ambulatorial",
        "emergencia", "unir_remessas_emergencia",
        "internamento", "unir_remessas_hospitalar"
    )
}

; Guarda de carregamento: toda chave que o formulario oferece precisa existir
; na tela, senao o macro aceita um tipo que a tela recusa no meio da remessa.
ConfirmarTiposConhecidosPelaTelaUnir() {
    for chave in RotulosTipoContaUnir() {
        if !FFCV_REMESSA_TIPO_CODIGO.Has(chave)
            throw ErroFatal("O tipo de conta " chave " esta no formulario do macro de unir remessas "
                . "porem nao existe na tela de manutencao de remessa"
                , "ConfirmarTiposConhecidosPelaTelaUnir", chave)
    }
}

; ─── Entrada do operador ───────────────────────────────────────────────────
; A lista de remessas e a regra compartilhada, como no macro de protocolacao:
; virgula separa, so digitos, espacos e vazios nao contam, e remessa repetida e
; recusada antes de o FFCV ser tocado. O minimo e o mesmo da remessa, porque e
; o numero que o FFCV aceita consultar.
ValidarListaRemessasUnir(texto) {
    if Type(texto) != "String" || Trim(texto) = ""
        throw ValueError("Informe ao menos uma remessa (recebido: "
            DescreverValorRecusado(texto) ")", "ValidarListaRemessasUnir", texto)

    remessas := []
    vistas := Map()
    for bruto in StrSplit(texto, ",") {
        remessa := Trim(bruto)
        if (remessa = "")
            continue
        if !DigitosValidos(remessa, Configuracao.DigitosRemessaMin)
            throw ValueError("Remessa deve conter somente dígitos e no mínimo "
                Configuracao.DigitosRemessaMin " dígitos (recebido: "
                DescreverValorRecusado(remessa) ")", "ValidarListaRemessasUnir", remessa)
        if vistas.Has(remessa)
            throw ValueError("A lista contém remessa repetida (recebido: "
                DescreverValorRecusado(remessa) ")", "ValidarListaRemessasUnir", remessa)
        vistas[remessa] := true
        remessas.Push(remessa)
    }

    if !remessas.Length
        throw ValueError("Informe ao menos uma remessa (recebido: "
            DescreverValorRecusado(texto) ")", "ValidarListaRemessasUnir", texto)
    return remessas
}

; ─── O convenio ────────────────────────────────────────────────────────────
; O convenio sai do proprio relatorio no ambulatorial e do formulario no
; hospitalar: a coluna CD_CONVENIO existe no primeiro e nao no segundo (1.37).
; Quem le do relatorio recusa dois convenios diferentes na mesma execucao —
; mandar contas de outro convenio para a remessa daria uma recusa do MV por
; conta, que e o modo de falhar que o filtro por convenio ja resolveu (1.36).
;
; A leitura usa o mesmo parse do relatorio que a lista de contas usa, em
; LerLinhasCsv, no modulo dos relatorios: cada macro escolhe as colunas.
ConvenioPorRemessa(contasPorRemessa, relatorio, colunaConvenio) {
    if (colunaConvenio = "")
        return Map("convenio", "", "precisa_do_formulario", true)

    cabecalho := relatorio["cabecalho"]
    indiceConvenio := IndiceColunaCsv(cabecalho, colunaConvenio)
    indiceRemessa := IndiceColunaCsv(cabecalho, "CD_REMESSA")

    convenios := Map()
    ordem := []
    for campos in relatorio["linhas"] {
        if (campos.Length <= indiceConvenio || campos.Length <= indiceRemessa)
            continue
        remessa := ExtrairDigitos(campos[indiceRemessa + 1])
        if (remessa = "" || !contasPorRemessa.Has(remessa) || !contasPorRemessa[remessa].Length)
            continue
        convenio := ExtrairDigitos(campos[indiceConvenio + 1])
        if (convenio = "" || convenios.Has(convenio))
            continue
        convenios[convenio] := true
        ordem.Push(convenio)
    }

    ; Dois convenios no mesmo relatorio: recusa antes de tocar no MV, com os
    ; dois numeros na mensagem, pela regra de B21.
    if (ordem.Length > 1)
        throw ValueError("As remessas informadas têm convênios diferentes ("
            JoinTextos(ordem, ", ") "). Selecione remessas de um só convênio."
            , "ConvenioPorRemessa", JoinTextos(ordem, ", "))

    if (ordem.Length = 0)
        throw ValueError("O relatório não trouxe o convênio das remessas"
            , "ConvenioPorRemessa", colunaConvenio)
    return Map("convenio", ordem[1], "precisa_do_formulario", false)
}

; Map nao guarda ordem, e a mensagem de recusa precisa nomear os dois numeros
; na ordem em que apareceram: por isso a ordem fica num Array proprio e o Map
; so evita repeticao. Mesmo motivo do desempate do convenio predominante (1.36).
ValidarConvenioDoFormulario(texto, tipoConta) {
    if tipoConta = "internamento" {
        if Type(texto) != "String"
            || !DigitosValidos(texto, Configuracao.DigitosConvenioMin)
            throw ValueError("O tipo Internamento exige o número do convênio (recebido: "
                DescreverValorRecusado(texto) ")", "ValidarConvenioDoFormulario", texto)
        return Trim(texto)
    }
    return ""
}

