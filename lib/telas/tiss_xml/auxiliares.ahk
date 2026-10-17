; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Validacao do fluxo antes de tocar no MV e resolucao das imagens da tela.
; O nome do XML deriva da remessa; a pasta vem de Configuracao.PastaXml.

CaminhoXml(remessa) {
    if !RemessaValida(remessa)
        throw ValueError("Remessa inválida para gerar o XML: use somente dígitos e no mínimo "
            Configuracao.DigitosRemessaMin " dígitos (recebido: "
            DescreverValorRecusado(remessa) ")", "CaminhoXml", remessa)
    return Configuracao.PastaXml "\" remessa ".xml"
}

; Criada antes do MV ser tocado: pasta ausente faz o MV recusar o caminho sem
; devolver sinal, e o .xml nao seria gravado. O núcleo recebe a pasta porque
; Configuracao.PastaXml é somente leitura e um probe não pode redirecioná-la,
; o mesmo motivo de IniciarRegistroNaPasta.
PrepararPastaXml() {
    return PrepararPastaXmlEm(Configuracao.PastaXml)
}

PrepararPastaXmlEm(pasta) {
    if (pasta is String) && Trim(pasta) != "" {
        if DirExist(pasta)
            return true
        if DirCreate(pasta) || DirExist(pasta)
            return true
        throw ErroFatal("Não consegui criar a pasta " pasta
            " para gravar o XML da remessa.", "PrepararPastaXmlEm")
    }
    throw ValueError("Pasta de XML inválida (recebido: "
        DescreverValorRecusado(pasta) ")", "PrepararPastaXmlEm", pasta)
}

; Cada imagem nomeia o que prova, não a tela em que aparece. A área de busca é
; o Client inteiro em todas elas: a posição de nenhuma delas foi medida, e a
; faixa estreita das outras telas seria inferência.
CaminhoImagemTiss(tipo) {
    switch tipo {
        case "lista_valores":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemTissXmlListaValoresSource,
                Configuracao.CaminhoImagemTissXmlListaValoresDistribuicao
            ])
        case "painel_gerado":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemTissXmlPainelGeradoSource,
                Configuracao.CaminhoImagemTissXmlPainelGeradoDistribuicao
            ])
        case "substituir":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemTissXmlSubstituirSource,
                Configuracao.CaminhoImagemTissXmlSubstituirDistribuicao
            ])
        case "gerado_sucesso":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemTissXmlGeradoSucessoSource,
                Configuracao.CaminhoImagemTissXmlGeradoSucessoDistribuicao
            ])
        default:
            throw ValueError("Imagem da tela de XML desconhecida", "CaminhoImagemTiss", tipo)
    }
}