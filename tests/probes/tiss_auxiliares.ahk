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
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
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
        "codigo_convenio", ["tiss_codigo_convenio.png", "tiss_codigo_convenio.png"],
        "log_evento", ["tiss_log_evento.png", "tiss_log_evento.png"],
        "painel_gerado", ["tiss_xml_gerado.png", "tiss_xml_gerado.png"],
        "substituir", ["xml_substituir.png", "xml_substituir.png"],
        "gerado_sucesso", ["xml_gerado_sucesso.png", "xml_gerado_sucesso.png"])
    caminhosImagem := Configuracao.CaminhosImagem
    for tipo, dados in esperadoImagens {
        caminhos := caminhosImagem["tiss_xml." tipo]
        if (caminhos[1] != "assets\tiss_xml\" dados[1]
            || caminhos[2] != "ImageSearch\" dados[2])
            throw Error("Caminhos da imagem " tipo " fora do esperado")
    }

    try {
        CaminhoImagemTiss("inexistente")
        throw Error("Imagem desconhecida foi aceita")
    } catch ValueError as erro {
        if (erro.What != "CaminhoImagemTiss" || erro.Extra != "inexistente")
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
