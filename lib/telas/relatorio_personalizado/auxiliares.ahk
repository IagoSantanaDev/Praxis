; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Validação e prova de gravação do .csv. Tudo aqui roda antes de o fluxo tocar
; no MV ou devolve falso: nenhum item de menu e nenhum nome de arquivo é
; adivinhado a partir do que a tela mostrou.

NomeArquivoCsvValido(nomeArquivo) {
    if Type(nomeArquivo) != "String" || Trim(nomeArquivo) == ""
        return false
    ; Windows recusa estes caracteres, e ponto ou espaço no fim é removido em
    ; silêncio: o arquivo sairia com outro nome do que o macro pediu.
    if RegExMatch(nomeArquivo, '[<>|"\\/:*?]')
        return false
    if RegExMatch(nomeArquivo, '[ .]$')
        return false
    if RegExMatch(nomeArquivo, 'i)^(con|prn|aux|nul|com[1-9]|lpt[1-9])$')
        return false
    return true
}

CaminhoRelatorioCsv(nomeArquivo) {
    if !NomeArquivoCsvValido(nomeArquivo)
        throw ValueError("Nome do arquivo do relatório inválido (recebido: "
            DescreverValorRecusado(nomeArquivo) ")", "CaminhoRelatorioCsv", nomeArquivo)
    return Configuracao.PastaTrabalho "\" nomeArquivo ".csv"
}

SelecaoRelatorioValida(quantidadeDowns, rotuloRelatorio) {
    if Type(quantidadeDowns) != "Integer" || quantidadeDowns < 1
        throw ValueError("Quantidade de Downs inválida (recebido: "
            DescreverValorRecusado(quantidadeDowns) ")", "SelecaoRelatorioValida", quantidadeDowns)
    if Type(rotuloRelatorio) != "String" || Trim(rotuloRelatorio) == ""
        throw ValueError("Rótulo do relatório inválido (recebido: "
            DescreverValorRecusado(rotuloRelatorio) ")", "SelecaoRelatorioValida", rotuloRelatorio)
}

TextoGeradorValido(textoGerador) {
    if Type(textoGerador) != "String" || Trim(textoGerador) == ""
        throw ValueError("Texto do gerador inválido (recebido: "
            DescreverValorRecusado(textoGerador) ")", "TextoGeradorValido", textoGerador)
}

; O Windows substitui o .csv sem pedir confirmação, então só a data de gravação
; separa o arquivo desta rodada do que sobrou da anterior.
DataGravacaoCsv(caminhoCsv) {
    if !FileExist(caminhoCsv)
        return ""
    return FileGetTime(caminhoCsv, "M")
}

GravacaoAtualizada(caminhoCsv, dataAnterior) {
    atual := DataGravacaoCsv(caminhoCsv)
    if atual == ""
        return false
    if dataAnterior == ""
        return true
    ; ">=" entre dois textos compara número no AutoHotkey; a data de gravação
    ; é texto de largura fixa e a comparação de texto é a explícita.
    return StrCompare(atual, dataAnterior, true) > 0
}

GravacaoConfirmada(caminhoCsv, dataAnterior, timeoutMs) {
    return Aguardar(() => GravacaoAtualizada(caminhoCsv, dataAnterior), timeoutMs)
}

; "Esperar estabilizar/aparecer" no arquivo de fluxo é aparecer e depois ficar
; igual por EstabilidadeTela. Devolve o hwnd pronto ou 0, e o chamador decide a
; mensagem: some com a espera e o fluxo clica numa tela que ainda está montando.
EsperarJanelaRelatorio(criterio, timeoutMs) {
    hwnd := 0
    Aguardar(() => (hwnd := WinExist(criterio)) != 0, timeoutMs)
    if !hwnd
        return 0
    if !AguardarTelaEstavel("ahk_id " hwnd, Configuracao.EstabilidadeTela, timeoutMs)
        return 0
    return hwnd
}