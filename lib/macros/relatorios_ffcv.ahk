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
