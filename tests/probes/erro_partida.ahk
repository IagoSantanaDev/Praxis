#Requires AutoHotkey v2.0
#SingleInstance Off

; Prova que DescreverErro nunca lanca e nunca perde a origem. A funcao
; roda dentro do catch de partida.ahk:40, entao um TypeError lancado aqui
; seria uma falha de partida silenciosa, e um Extra omitido seria um operador
; olhando "linha 12" sem saber o que procurar.
;
; Os oito casos fecham a porta: erro com Extra (simbolo), ErroFatal do projeto
; (What = funcao), os quatro nao-Error, sendo Map e objeto de classe os que
; lancavam TypeError na versao anterior deste fix, e Error com Extra objeto
; (Map e Array), hoje impossivel pelo construtor e alcancado por atribuicao —
; ver o comentario dos casos 7 e 8.
;
; O caso de Extra usa o construtor Error e nao um simbolo indefinido de
; verdade: o aviso de variavel global nunca atribuida e emitido na carga, abre
; dialogo modal e nao entra no catch, o que travaria o probe inteiro. Medido
; em 2026-10-09 no v2.0.26 instalado.
#Include ..\..\lib\incluir.ahk

probe_marcador := A_Temp "\Praxis\erro_partida-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

class ProbeObjeto
{
}

try {
    ; ─── 1. Erro com Extra: e o formato dos erros do proprio interpretador,
    ; Message generica, What vazio, Extra = simbolo ───
    nativo := DescreverErro(Error("Mensagem generica", "", "simboloQueNaoExiste"), "Falha inesperada na partida")
    if !InStr(nativo, "Simbolo: simboloQueNaoExiste")
        throw Error("Erro com Extra perdeu o simbolo; veio`n" nativo)
    if !InStr(nativo, "Arquivo: ")
        throw Error("Erro com Extra perdeu o par arquivo/linha; veio`n" nativo)

    ; ─── 2. ErroFatal do projeto: Extra vazio, What = funcao ───
    fatal := DescreverErro(ErroFatal("Mensagem de teste", "FuncaoDeTeste"), "Falha inesperada na partida")
    if !InStr(fatal, "Origem: FuncaoDeTeste")
        throw Error("ErroFatal perdeu a origem; veio`n" fatal)
    if InStr(fatal, "Simbolo: ")
        throw Error("ErroFatal nao deveria ter Simbolo: Extra vem vazio; veio`n" fatal)

    ; ─── 3 e 4. Escalares: tipo e valor ───
    inteiro := DescreverErro(42, "Falha inesperada na partida")
    if !InStr(inteiro, "Integer 42")
        throw Error("Inteiro perdeu tipo ou valor; veio`n" inteiro)

    texto := DescreverErro("texto solto", "Falha inesperada na partida")
    if !InStr(texto, "String texto solto")
        throw Error("String perdeu tipo ou valor; veio`n" texto)

    ; ─── 5 e 6. Objetos: so o tipo, sem lancar ───
    mapa := DescreverErro(Map("a", 1), "Falha inesperada na partida")
    if !(mapa == "Falha inesperada na partida: Map")
        throw Error("Map deveria mostrar somente o tipo; veio`n" mapa)

    objeto := DescreverErro(ProbeObjeto(), "Falha inesperada na partida")
    if !(objeto == "Falha inesperada na partida: ProbeObjeto")
        throw Error("Objeto de classe deveria mostrar somente o tipo; veio`n" objeto)

    ; ─── 7 e 8. Error com Extra objeto: nao lanca, e mantem mensagem e origem ───
    ; Medido em AutoHotkey v2.0.30: o construtor Error(msg, what, extra) coerce
    ; Medido em 2.0.30: o construtor Error(msg, what, extra) coerce Extra para
    ; String, e objeto vira string vazia. Os quatro throw do projeto passaram
    ; Array/Map por ele, e o valor se perdia antes de qualquer catch. A decisao
    ; de 2026-10-11 foi colocar o valor na mensagem; os casos abaixo exercitam
    ; a forma de producao depois da mudanca: o valor viaja no Message e Extra
    ; fica vazio, entao nenhum Simbolo indevido aparece.
    erroOcr := ValueError(
        "Origem da regiao deve conter coordenadas inteiras nao negativas (recebido: x=-1, y=2)",
        "LerRegiaoOcr"
    )
    valorNaMensagem := DescreverErro(erroOcr, "Falha inesperada na execucao do macro")
    if !InStr(valorNaMensagem, "Origem: LerRegiaoOcr")
        throw Error("Valor na mensagem perdeu a origem; veio`n" valorNaMensagem)
    if !InStr(valorNaMensagem, "(recebido: x=-1, y=2)")
        throw Error("Valor na mensagem nao chegou ao resumo; veio`n" valorNaMensagem)
    if InStr(valorNaMensagem, "Simbolo: ")
        throw Error("Extra vazio nao deveria virar Simbolo; veio`n" valorNaMensagem)

    ; O formato do valor tem que sobreviver a Array e a Map, porque os quatro
    ; throw passam um dos dois. O valor esperado vem de DescreverValorRecusado,
    ; e nao escrito a mao: se o formato mudar, a asercao quebra.
    erroFilho := ValueError(
        "Argumentos devem ser fornecidos em um Array (recebido: "
            DescreverValorRecusado(["--testes", 42]) ")",
        "ExecutarFilho"
    )
    valorArray := DescreverErro(erroFilho, "Falha inesperada na execucao do macro")
    if !InStr(valorArray, "Origem: ExecutarFilho")
        throw Error("Valor de Array perdeu mensagem ou origem; veio`n" valorArray)
    if !InStr(valorArray, "[--testes, 42]")
        throw Error("Valor de Array nao chegou ao resumo; veio`n" valorArray)
    ; Aninhamento continua distinguivel: um Array dentro de outro mantem o
    ; colchete, que e o que separa ['a', [1, 2]] de ['a', '[1, 2]'].
    if (DescreverValorRecusado(["a", [1, 2]]) != "[a, [1, 2]]")
        throw Error("Array aninhado nao preservou o colchete interno")

    arrayCiclico := []
    arrayCiclico.Push(arrayCiclico)
    if (DescreverValorRecusado(arrayCiclico) != "[[ciclo]]")
        throw Error("Array ciclico nao foi identificado")
    arrayCiclico.Pop()

    mapCiclico := Map()
    mapCiclico["self"] := mapCiclico
    if (DescreverValorRecusado(mapCiclico) != "{self=[ciclo]}")
        throw Error("Map ciclico nao foi identificado")
    mapCiclico.Delete("self")

    valorCompartilhado := ["a"]
    if (DescreverValorRecusado([valorCompartilhado, valorCompartilhado]) != "[[a], [a]]")
        throw Error("Referencia compartilhada em ramos distintos foi marcada como ciclo")

    chaveObjeto := []
    mapComChaveObjeto := Map(chaveObjeto, "valor")
    if (DescreverValorRecusado(mapComChaveObjeto) != "{Array=valor}")
        throw Error("Chave-objeto de Map nao foi descrita pelo tipo")

    limiteProfundidade := Configuracao.LimiteProfundidadeValorRecusado
    profundo := "fim"
    quantidadeContainers := limiteProfundidade + 1
    Loop quantidadeContainers
        profundo := [profundo]
    esperadoProfundidade := "<profundidade>"
    Loop limiteProfundidade
        esperadoProfundidade := "[" esperadoProfundidade "]"
    if (DescreverValorRecusado(profundo) != esperadoProfundidade)
        throw Error("Limite de profundidade nao foi aplicado")

    limiteTexto := Configuracao.LimiteUnidadesUtf16ValorRecusado
    sufixoTruncado := "[truncado]"
    tamanhoSufixo := StrLen(sufixoTruncado)
    tamanhoPrefixo := limiteTexto - tamanhoSufixo
    valorLongo := ""
    tamanhoValorLongo := limiteTexto + 44
    Loop tamanhoValorLongo
        valorLongo .= "x"
    textoLongo := DescreverValorRecusado(valorLongo)
    if (StrLen(textoLongo) != limiteTexto
        || SubStr(textoLongo, 1, tamanhoPrefixo) != SubStr(valorLongo, 1, tamanhoPrefixo)
        || SubStr(textoLongo, tamanhoPrefixo + 1) != sufixoTruncado)
        throw Error("Limite de texto ou sufixo de truncamento incorreto")

    if (tamanhoPrefixo >= 2) {
        emoji := Chr(0x1F600)
        valorUnicode := ""
        caracteresAntesEmoji := tamanhoPrefixo - 1
        Loop caracteresAntesEmoji
            valorUnicode .= "a"
        valorUnicode .= emoji
        caracteresDepoisEmoji := tamanhoSufixo + 2
        Loop caracteresDepoisEmoji
            valorUnicode .= "x"
        textoUnicode := DescreverValorRecusado(valorUnicode)
        prefixoUnicode := ""
        Loop caracteresAntesEmoji
            prefixoUnicode .= "a"
        if (StrLen(textoUnicode) != limiteTexto - 1
            || textoUnicode != prefixoUnicode "[truncado]")
            throw Error("Limite UTF-16 dividiu surrogate em vez de recuar")

        valorUnicodeAjustado := ""
        caracteresAntesEmojiCompleto := tamanhoPrefixo - 2
        Loop caracteresAntesEmojiCompleto
            valorUnicodeAjustado .= "a"
        valorUnicodeAjustado .= emoji
        Loop caracteresDepoisEmoji
            valorUnicodeAjustado .= "x"
        textoUnicodeAjustado := DescreverValorRecusado(valorUnicodeAjustado)
        if (StrLen(textoUnicodeAjustado) != limiteTexto
            || SubStr(textoUnicodeAjustado, caracteresAntesEmojiCompleto + 1, 2) != emoji
            || SubStr(textoUnicodeAjustado, tamanhoPrefixo + 1) != sufixoTruncado)
            throw Error("Limite UTF-16 cortou surrogate que cabia inteiro")
    }

    ; A guarda de IsObject continua sendo defesa: um throw legado que ainda
    ; atribua Extra objeto depois de construir nao pode derrubar o resumo.
    erroLegado := ValueError("Mensagem de teste", "FuncaoDeTeste")
    erroLegado.Extra := Map("x", -1)
    if Type(erroLegado.Extra) != "Map"
        throw Error("Cenario do probe quebrado: atribuicao de Extra objeto nao vingou")
    extraObjeto := DescreverErro(erroLegado, "Falha inesperada na execucao do macro")
    if !InStr(extraObjeto, "Origem: FuncaoDeTeste")
        throw Error("Extra Map perdeu mensagem ou origem; veio`n" extraObjeto)
    if InStr(extraObjeto, "Simbolo: ")
        throw Error("Extra Map nao deveria virar Simbolo; veio`n" extraObjeto)
} catch as erro {
    RegistrarFalhaProbe(erro)
}

FileAppend("OK: erro_partida`n", probe_marcador, "UTF-8")
if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: erro de partida")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: erro_partida`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}