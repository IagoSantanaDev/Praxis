; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Qual relatorio do FFCV corresponde a que tipo de conta, e por qual coluna cada
; relatorio entrega a conta e o convenio. Dois macros consomem esta tabela — o
; de protocolacao de documentos e o de unir remessas — e ela mora aqui porque os
; dois leem o mesmo relatorio do MV: um deles mudando de numero ou de rotulo
; sozinho seria duas verdades para a mesma tela (decisao de 2026-10-15).
;
; O nome do arquivo gerado NAO mora aqui: ele e de quem executa, para um macro
; nao sobrescrever o .csv do outro.
;
; A chave e a do tipo de ENVIO, que e como os dois macros falam do relatorio.
; O tipo de CONTA, que a tela do FFCV usa, tem outro vocabulario — "ambulatorio"
; e "emergencia" leem o relatorio ambulatorial e "internamento" le o hospitalar;
; a tabela de conversao e da tela, em FFCV_REMESSA_TIPO_CODIGO. Ficar com as
; duas chaves aqui seria obrigar um macro a traduzir a chave do outro toda vez.

; downs: numero de Downs ate o relatorio. rotulo: texto do Edit1 do modal.
; coluna_conta: coluna do cabecalho onde esta o numero da conta. coluna_convenio:
; coluna do cabecalho com o codigo do convenio, vazia quando o relatorio nao a
; tem — o hospitalar nao tem, e por isso o convenio vem do formulario (1.37).
RelatoriosPorTipoDeEnvio() {
    return Map(
        "ambulatorial", Map(
            "downs", 121,
            "rotulo", "RELATÓRIO DE ATENDIMENTOS DAS REMESSAS AMBULATORIAIS",
            "coluna_conta", "CD_REG_AMB",
            "coluna_convenio", "CD_CONVENIO"
        ),
        "hospitalar", Map(
            "downs", 177,
            "rotulo", "CONSULTA REMESSA E MAQUINETA DAS CONTAS DE INTERNAÇÃO",
            "coluna_conta", "CONTA",
            "coluna_convenio", ""
        )
    )
}

RegraDoTipoDeEnvio(tipoEnvio) {
    relatorios := RelatoriosPorTipoDeEnvio()
    if !(tipoEnvio is String) || !relatorios.Has(tipoEnvio)
        throw ValueError("Tipo de envio sem relatorio conhecido (recebido: "
            DescreverValorRecusado(tipoEnvio) ")", "RegraDoTipoDeEnvio", tipoEnvio)
    return relatorios[tipoEnvio]
}

; Convenio pelo proprio relatorio, quando o relatorio tem a coluna.
ConvenioDoRelatorio(regra) {
    return regra.Has("coluna_convenio") ? regra["coluna_convenio"] : ""
}

; ─── Do vocabulario da tela de remessa para o do relatorio ────────────────
; O tipo de conta e a chave que a tela do FFCV conhece; o tipo de envio e a
; chave do relatorio. A conversao e a unica ponte entre os dois vocabularios,
; e fica aqui porque e do relatorio saber qual tipo de conta ele le.

ClaveRelatorioDoTipoDeConta(tipoConta) {
    if (tipoConta = "ambulatorio") || (tipoConta = "emergencia")
        return "ambulatorial"
    if (tipoConta = "internamento")
        return "hospitalar"
    throw ValueError("Tipo de conta sem relatorio conhecido (recebido: "
        DescreverValorRecusado(tipoConta) ")", "ClaveRelatorioDoTipoDeConta", tipoConta)
}

RelatorioDoTipoDeConta(tipoConta) {
    return RegraDoTipoDeEnvio(ClaveRelatorioDoTipoDeConta(tipoConta))
}
; ─── Leitura do relatorio ──────────────────────────────────────────────────
; O relatorio do FFCV chega como .csv com BOM, separado por ponto e virgula. Os
; dois macros que leem relatorio — o de protocolacao de documentos e o de unir
; remessas — leem os mesmos arquivos do MV, e a coluna que interessa muda de um
; relatorio para o outro. Por isso o parse e um só e cada macro escolhe as
; colunas: um parse por macro seria duplicata real de um formato que muda com o
; MV.

; O .csv e lido uma vez so e devolve o cabecalho e as linhas ja partidas:
; `LerContasPorRemessa` escolhe a coluna da conta e o macro de unir remessas
; escolhe a do convenio, e cada um deles ter seu proprio parse do mesmo arquivo
; seria duplicata real de um formato que muda com o MV.
LerLinhasCsv(caminhoCsv) {
    if !FileExist(caminhoCsv)
        throw Error("Arquivo de contas não encontrado: " caminhoCsv, "LerLinhasCsv")

    ; O .csv do MV chega com BOM e FileRead em "UTF-8" o descarta: medido em
    ; 2.0.30, o mesmo arquivo lido como "RAW" gruda o BOM no nome da primeira
    ; coluna e a busca por CD_REMESSA não acha.
    conteudo := FileRead(caminhoCsv, Configuracao.CodificacaoUtf8)
    linhas := StrSplit(StrReplace(StrReplace(conteudo, "`r`n", "`n"), "`r", "`n"), "`n")
    if (linhas.Length < 2)
        throw Error("O relatório não tem linhas de dados", "LerLinhasCsv")

    linhasPartidas := []
    Loop (linhas.Length - 1) {
        linha := Trim(linhas[A_Index + 1])
        if (linha = "")
            continue
        linhasPartidas.Push(StrSplit(linha, ";"))
    }

    return Map(
        "cabecalho", StrSplit(linhas[1], ";"),
        "linhas", linhasPartidas
    )
}

; As contas por remessa. A coluna da conta e a do relatorio, e ela muda entre os
; dois: nos dois relatorios medidos a conta aparece em posicoes diferentes
; (CD_REG_AMB na sexta, CONTA na oitava), e ler por posicao fixa mandaria a conta
; errada para o protocolo sem nenhum sinal na tela.
LerContasPorRemessa(caminhoCsv, colunaConta) {
    relatorio := LerLinhasCsv(caminhoCsv)
    cabecalho := relatorio["cabecalho"]
    indiceConta := IndiceColunaCsv(cabecalho, colunaConta)
    indiceRemessa := IndiceColunaCsv(cabecalho, "CD_REMESSA")

    contasPorRemessa := Map()
    contasVistas := Map()
    for campos in relatorio["linhas"] {
        if (campos.Length <= indiceConta || campos.Length <= indiceRemessa)
            continue

        remessa := ExtrairDigitos(campos[indiceRemessa + 1])
        conta := ExtrairDigitos(campos[indiceConta + 1])
        if (remessa = "" || conta = "")
            continue
        ; A conta e deduplicada no relatorio inteiro, e nao dentro da remessa:
        ; o MV pode repetir a conta em outra linha, e reenvi-la no mesmo envio
        ; geraria um protocolo com a mesma conta duas vezes.
        if contasVistas.Has(conta)
            continue
        contasVistas[conta] := true

        if !contasPorRemessa.Has(remessa)
            contasPorRemessa[remessa] := []
        contasPorRemessa[remessa].Push(conta)
    }
    return contasPorRemessa
}

; Devolve o índice já sem o um: o for do AutoHotkey conta a partir de 1 e o
; campo é lido por StrSplit, que também conta a partir de 1.
IndiceColunaCsv(cabecalho, nome) {
    for indice, coluna in cabecalho {
        if (StrUpper(Trim(coluna)) = StrUpper(nome))
            return indice - 1
    }
    throw Error("O relatório de contas não tem a coluna " nome, "IndiceColunaCsv", nome)
}

ExtrairDigitos(valor) {
    return RegExReplace(Trim(valor), "\D")
}
