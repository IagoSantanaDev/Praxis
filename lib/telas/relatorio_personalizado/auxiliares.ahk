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

CaminhoRelatorioCsvParaSalvar(caminhoCsv) {
    return SubStr(caminhoCsv, 1, -4)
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

; Mesmo instante de escrita com precisão de 100 ns, que é o que o Windows
; guarda. FileGetTime só devolve segundo: medido em AutoHotkey 2.0.30, duas
; escritas dentro do mesmo segundo ficam idênticas em "M" e diferentes no
; FILETIME (cerca de 1 ms), e é isso que evita o falso negativo de um .csv
; gravado no mesmo segundo da medição.
;
; Sai como texto de 19 dígitos porque a comparação é de texto: um inteiro
; desse tamanho não cabe na precisão de double, e os dois valores diferem por
; unidades de 100 ns. O relatório da rodada continua usando DataGravacaoCsv,
; que é legível.
DataGravacaoCsvPrecisa(caminhoCsv) {
    if !FileExist(caminhoCsv)
        return ""
    ; CreateFileW: GENERIC_READ, compartilhamento total, sem descritor de
    ; segurança, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, sem template.
    handle := DllCall("CreateFileW", "Str", caminhoCsv, "UInt", 0x80000000, "UInt", 7
        , "Ptr", 0, "UInt", 3, "UInt", 0x80, "Ptr", 0, "Ptr")
    if (handle = -1 || handle = 0xFFFFFFFFFFFFFFFF)
        return ""
    criacao := 0, acesso := 0, escrita := 0
    DllCall("GetFileTime", "Ptr", handle, "UInt64*", &criacao, "UInt64*", &acesso
        , "UInt64*", &escrita, "Int")
    DllCall("CloseHandle", "Ptr", handle)
    return Format("{:019}", escrita)
}

GravacaoAtualizada(caminhoCsv, dataAnterior) {
    atual := DataGravacaoCsvPrecisa(caminhoCsv)
    if atual == ""
        return false
    if dataAnterior == ""
        return true
    ; ">=" entre dois textos compara número no AutoHotkey; a data de gravação
    ; é texto de largura fixa e a comparação de texto é a explícita.
    return StrCompare(atual, dataAnterior, true) > 0
}