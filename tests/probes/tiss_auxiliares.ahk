#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova o que da para provar sem MV: o contrato do caminho do .xml, a criacao
; da pasta e a fiacao das quatro imagens. A gravacao no Edit1 e a leitura do
; popup dependem da tela real do MV.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\tiss_xml\constantes.ahk
#Include ..\..\lib\telas\tiss_xml\auxiliares.ahk

probe_marcador := A_Temp "\Praxis\tiss_auxiliares-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    esperado := Configuracao.PastaTrabalho "\XML\516837.xml"
    if (CaminhoXml("516837") != esperado)
        throw Error("Caminho do XML fora do esperado: " CaminhoXml("516837"))
    ; zeros a esquerda sao preservados: o nome do arquivo e o que o MV grava.
    if (CaminhoXml("000123") != Configuracao.PastaTrabalho "\XML\000123.xml")
        throw Error("Caminho do XML perdeu os zeros a esquerda")

    for remessa in ["516837", "000123"] {
        if !RemessaValida(remessa)
            throw Error("Remessa valida foi recusada: " remessa)
        try {
            CaminhoXml(remessa)
        } catch ValueError as erro {
            throw Error("Remessa valida foi recusada por CaminhoXml: " remessa)
        }
    }
    try {
        CaminhoXml("12345")
        throw Error("Remessa curta foi aceita para gerar XML")
    } catch ValueError as erro {
        if (erro.What != "CaminhoXml" || !InStr(erro.Message, "12345")
            || !InStr(erro.Message, "no mínimo " Configuracao.DigitosRemessaMin " dígitos"))
            throw Error("Recusa de remessa curta nao identifica o campo nem o valor: " erro.Message)
    }

    ; O valor recusado viaja na mensagem: e a unica pista de quem chamou.
    try {
        CaminhoXml("516837,516838")
        throw Error("Remessa com virgula foi aceita")
    } catch ValueError as erro {
        if (erro.What != "CaminhoXml"
            || !InStr(erro.Message, "Remessa")
            || !InStr(erro.Message, "516837,516838"))
            throw Error("Recusa da remessa nao identifica o campo nem o valor: " erro.Message)
    }
    try {
        CaminhoXml(516837)
        throw Error("Remessa numerica foi aceita")
    } catch ValueError as erro {
        if !InStr(erro.Message, "recebido:")
            throw Error("Recusa nao traz o valor recebido: " erro.Message)
    }

    ; Criar a pasta duas vezes tem de continuar sendo sucesso: a segunda rodada
    ; acha a pasta que a primeira criou. O nucleo recebe a pasta porque
    ; Configuracao.PastaXml e somente leitura.
    pastaXml := A_Temp "\Praxis\tiss_xml_probe\XML"
    if !PrepararPastaXmlEm(pastaXml)
        throw Error("PrepararPastaXmlEm nao criou a pasta")
    if !PrepararPastaXmlEm(pastaXml)
        throw Error("PrepararPastaXmlEm falhou com a pasta ja existente")
    if !DirExist(pastaXml)
        throw Error("A pasta de XML nao existe depois de PrepararPastaXmlEm")
    DirDelete(A_Temp "\Praxis\tiss_xml_probe", true)
    try {
        PrepararPastaXmlEm("")
        throw Error("Pasta vazia foi aceita")
    } catch ValueError as erro {
        if (erro.What != "PrepararPastaXmlEm" || !InStr(erro.Message, "recebido:"))
            throw Error("Recusa da pasta nao identifica o valor: " erro.Message)
    }

    ; O que este probe pode provar e a fiacao dos quatro nomes: a resolucao
    ; depende de Configuracao.PastaAplicacao, que e A_ScriptDir, e rodando daqui
    ; aponta para tests\probes. Quem prova que os assets existem e o build,
    ; que aborta quando um asset obrigatorio falta.
    esperadoImagens := Map(
        "lista_valores", ["CaminhoImagemTissXmlListaValoresSource", "mv", "mv_consulta.png"],
        "painel_gerado", ["CaminhoImagemTissXmlPainelGeradoSource", "tiss_xml", "tiss_xml_gerado.png"],
        "substituir", ["CaminhoImagemTissXmlSubstituirSource", "tiss_xml", "xml_substituir.png"],
        "gerado_sucesso", ["CaminhoImagemTissXmlGeradoSucessoSource", "tiss_xml", "xml_gerado_sucesso.png"])
    for tipo, dados in esperadoImagens {
        origem := Configuracao.%dados[1]%
        if !InStr(origem, "assets\" dados[2] "\" dados[3])
            throw Error("Origem da imagem " tipo " fora do esperado: " origem)
    }
    if !InStr(Configuracao.CaminhoImagemTissXmlListaValoresDistribuicao, "ImageSearch\mv_consulta.png")
        throw Error("Distribuicao da imagem da lista de valores fora do esperado")
    if !InStr(Configuracao.CaminhoImagemTissXmlPainelGeradoDistribuicao, "ImageSearch\tiss_xml_gerado.png")
        throw Error("Distribuicao da imagem do painel fora do esperado")
    if !InStr(Configuracao.CaminhoImagemTissXmlSubstituirDistribuicao, "ImageSearch\xml_substituir.png")
        throw Error("Distribuicao da imagem de substituicao fora do esperado")
    if !InStr(Configuracao.CaminhoImagemTissXmlGeradoSucessoDistribuicao, "ImageSearch\xml_gerado_sucesso.png")
        throw Error("Distribuicao da imagem de sucesso fora do esperado")

    try {
        CaminhoImagemTiss("inexistente")
        throw Error("Imagem desconhecida foi aceita")
    } catch ValueError as erro {
        if (erro.What != "CaminhoImagemTiss")
            throw Error("Recusa da imagem desconhecida nao identifica a origem: " erro.What)
    }

    FileAppend("OK: tiss_auxiliares`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: tiss_auxiliares")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: tiss_auxiliares`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
