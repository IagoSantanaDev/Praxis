#Requires AutoHotkey v2.0
#SingleInstance Force

; Manifesto do macro de remessa por protocolo. O que importa aqui nao e a
; lista de campos, e as quatro relacoes entre eles: o par de datas, o
; desligamento do Imprimir por data, a forca do Imprimir pelo checkbox e o
; desligamento de Remessa e Competencia pelo mesmo checkbox. Um id apontado
; errado aqui vira campo que nunca desliga e nunca exige, que e falha silenciosa.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\resultados.ahk
#Include ..\..\lib\base\utilitarios.ahk
; CatalogoParaUI converte `mesma_linha` com JSON.true, e JSON so existe com a
; biblioteca versionada. Sem este include o probe falha em runtime dentro de
; catalogo.ahk — e e a origem do aviso "#Warn JSON" que a aplicacao tambem
; mostrava, sem ele perceber de onde vinha.
#include ..\..\vendor\JSON.ahk
#Include ..\..\lib\infra\validacao_catalogo.ahk
#include ..\..\lib\infra\catalogo.ahk
#include ..\..\lib\macros\regras_ffcv.ahk
#Include ..\..\lib\macros\parametros_manifesto.ahk
#Include ..\..\lib\macros\eventos_impressao.ahk
#Include ..\..\lib\macros\remessa_protocolo\regras.ahk
#Include ..\..\lib\macros\remessa_protocolo\macro.ahk
#Include ..\..\lib\macros\remessa_protocolo\manifesto.ahk

; Dublês das quatro telas que o macro chama. O manifesto nao abre MV, e quem
; mede aqui e o contrato do formulario; a orquestracao e do outro probe.
BaixarProtocolo(protocolo, coletarContas := true) {
    return Map("resultado", [], "eventos", [])
}

; A assinatura acompanha a da tela: a politica de supressao da impressao
; entrou com a impressao duplicada (decisao 2.00).
InserirContasNaRemessa(convenio, competencia, remessa, tipo, contas, imprimir
    , podeFechar := "", suprimirImpressao := "") {
    return Map("aceitas", contas, "recusadas", [], "remessa", "551", "eventos", [])
}

FecharRemessa(remessa, dataEntrega, dataVencimento) {
    return Map("remessa", remessa, "eventos", [])
}

GerarXmlTiss(remessa) {
    return probeXmlRaiz "\" remessa ".xml"
}

RecusaDaConta(motivo) {
    return Map("nivel", Configuracao.NivelItemAviso, "texto", motivo)
}

FFCV_REMESSA_TIPO_CODIGO := Map("ambulatorio", "3", "emergencia", "1", "internamento", "2")
FFCV_REMESSA_TIPO_COMBO := FFCV_REMESSA_TIPO_CODIGO

probe_marcador := A_Temp "\Praxis\manifesto_remessa_protocolo-" A_ScriptHwnd ".txt"
probeXmlRaiz := A_Temp "\Praxis\XML"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

ConferirIgual(obtido, esperado, contexto) {
    if (obterTexto(obtido) != obterTexto(esperado))
        throw Error("Divergencia em " contexto ": obtido " obterTexto(obtido)
            ", esperado " obterTexto(esperado))
}

obterTexto(valor) {
    if valor is Array {
        partes := []
        for item in valor
            partes.Push(obterTexto(item))
        return "[" JoinTextos(partes, ",") "]"
    }
    if valor is Map {
        partes := []
        for chave, item in valor
            partes.Push(chave "=" obterTexto(item))
        return "{" JoinTextos(partes, ",") "}"
    }
    if Type(valor) = "String"
        return '"' valor '"'
    return "" valor
}

EsperarValueError(acao, trecho) {
    capturado := false
    try {
        acao.Call()
    } catch ValueError as erro {
        capturado := true
        if !InStr(erro.Message, trecho)
            throw Error("Erro sem o trecho esperado (" trecho "): " erro.Message)
    }
    if !capturado
        throw Error("Era esperado erro contendo: " trecho)
}

MacroDaTela(macros, id) {
    for macro in macros {
        if macro["id"] = id
            return macro
    }
    throw Error("O catalogo para a tela nao tem o macro " id)
}

CampoDaTela(paraTela, id) {
    return Campo(paraTela, id)
}

Campo(manifesto, id) {
    for parametro in manifesto["parametros"] {
        if parametro["id"] = id
            return parametro
    }
    throw Error("O manifesto nao tem o campo " id)
}

try {
    manifesto := ManifestoMacroRemessaProtocolo()
    ValidarManifestoMacro(manifesto)

    ; ─── O que o operador ve ────────────────────────────────────────────────
    ConferirIgual(manifesto["id"], "remessa_protocolo", "id do macro")
    ConferirIgual(manifesto["registro"]["cabeçalho"], "Remessa | Protocolo | Descrição"
        , "cabecalho do bloco de itens")
    ConferirIgual(manifesto["parametros"].Length, 8, "oito campos")
    ConferirIgual(campo(manifesto, "protocolos")["obrigatorio"], true, "protocolo e obrigatorio")
    ConferirIgual(campo(manifesto, "tipo")["obrigatorio"], true, "tipo e obrigatorio")
    ConferirIgual(campo(manifesto, "remessa")["obrigatorio"], false, "remessa e opcional")
    ConferirIgual(campo(manifesto, "tipo")["opcoes"]
        , ["Ambulatório", "Emergência", "Internamento"], "as tres opcoes do tipo")

    ; ─── A competencia é mm/aaaa ────────────────────────────────────────────
    ; So mes e ano, sem dia. A dica e o texto que o operador le antes de
    ; digitar: prometer "dd/aaaa" manda preencher um dia que o campo nao tem, e
    ; o tipo do campo e o que decide se a tela abre o seletor de data.
    ConferirIgual(campo(manifesto, "competencia")["tipo"], Configuracao.TipoParametroMes
        , "competencia e campo de mes: input month mostra mm/aaaa e nao aceita dia")
    if !InStr(campo(manifesto, "competencia")["dica"], "mm/aaaa")
        throw Error("a dica da competencia nao diz mm/aaaa")
    if InStr(campo(manifesto, "competencia")["dica"], "dd/")
        throw Error("a dica da competencia promete dia, e o campo e so mes e ano")
    for id in ["data_entrega", "data_vencimento"] {
        ConferirIgual(campo(manifesto, id)["tipo"], Configuracao.TipoParametroData
            , id " e campo de data")
        if !InStr(campo(manifesto, id)["dica"], "dd/mm/aaaa")
            throw Error("a dica de " id " nao diz dd/mm/aaaa")
    }
    ; O rotulo do formulario e o que a tela traduz; nenhum rotulo pode ser o do
    ; combo da tela, que sao outros.
    for rotulo in campo(manifesto, "tipo")["opcoes"] {
        if ChaveTipoContaRemessa(rotulo) = ""
            throw Error("Opcao sem chave: " rotulo)
    }

    ; ─── Os pares na mesma linha e o padrao do Imprimir ─────────────────────
    ; `mesma_linha` vai nos **dois** campos de cada par: a tela so monta a linha
    ; de duas colunas quando encontra dois seguidos marcados. Com a chave num
    ; lado so, os dois saem empilhados e parece que a chave nao fez nada.
    ; Os dois checkbox nao usam a chave porque a tela agrupa checkbox por conta
    ; propria.
    for id in ["remessa", "competencia", "data_entrega", "data_vencimento"] {
        if (campo(manifesto, id)["mesma_linha"] != true)
            throw Error("mesma_linha de " id " ausente: o par so junta com a chave nos dois campos")
    }
    for id in ["imprimir", "uma_por_protocolo", "uma_por_conta"] {
        if campo(manifesto, id).Has("mesma_linha")
            throw Error(id " nao precisa de mesma_linha: a tela agrupa checkbox por conta propria")
    }

    ConferirIgual(campo(manifesto, "data_entrega")["exige_quando"], ["data_vencimento"]
        , "a entrega exige o vencimento")
    ConferirIgual(campo(manifesto, "data_vencimento")["exige_quando"], ["data_entrega"]
        , "o vencimento exige a entrega")
    ConferirIgual(campo(manifesto, "imprimir")["padrao"], 1
        , "o imprimir vem ativo por padrao")
    ConferirIgual(campo(manifesto, "uma_por_protocolo")["padrao"], 0
        , "uma remessa por protocolo continua desligado por padrao")
    ConferirIgual(campo(manifesto, "uma_por_conta")["padrao"], 0
        , "uma remessa por conta vem desligado por padrao")
    ConferirIgual(campo(manifesto, "uma_por_conta")["rotulo"], "Uma conta = uma remessa"
        , "o rotulo do terceiro checkbox")

    ; ─── "Uma conta" trava "Um protocolo" ───────────────────────────────────
    ConferirIgual(campo(manifesto, "uma_por_protocolo")["ligado_quando"], ["uma_por_conta"]
        , "marcar uma conta marca e trava um protocolo")
    if campo(manifesto, "uma_por_conta").Has("ligado_quando")
        throw Error("uma conta e o regente: nao pode ser travada por outro checkbox")

    ; ─── O Imprimir: forcado por qualquer um dos tres regentes ──────────────
    imprimir := campo(manifesto, "imprimir")
    ConferirIgual(imprimir["ligado_quando"]
        , ["uma_por_protocolo", "uma_por_conta", "data_entrega", "data_vencimento"]
        , "qualquer um dos regentes marca e trava o imprimir")
    if imprimir.Has("desligado_quando")
        throw Error("o imprimir nao pode ser desligado: checkbox usa ligado_quando")

    ; ─── Remessa e Competencia somem com o checkbox ────────────────────────
    for id in ["remessa", "competencia"]
        ConferirIgual(campo(manifesto, id)["desligado_quando"], ["uma_por_protocolo", "uma_por_conta"]
            , id " desliga com uma remessa por protocolo ou por conta")

    ; ─── O que a tela recebe ────────────────────────────────────────────────
    ; `mesma_linha` e `padrao` sao declarados em AHK e a tela so aceita boolean
    ; em `mesma_linha`. A ponte e `CatalogoParaUI`, que converte o inteiro da
    ; aplicacao em `JSON.true` — e `JSON.true` e um ComValue, nao o booleano
    ; `true`, e por isso a comparacao e contra ele. O cabecalho do registro
    ; atravessa a mesma ponte.
    paraTela := MacroDaTela(CatalogoParaUI(MontarCatalogo([manifesto])), "remessa_protocolo")
    ConferirIgual(paraTela["parametros"].Length, 9, "nove campos para a tela")
    ConferirIgual(paraTela["cabecalho"], "Remessa | Protocolo | Descrição"
        , "o cabecalho do registro chega a tela")
    for id in ["remessa", "competencia", "data_entrega", "data_vencimento"] {
        if (CampoDaTela(paraTela, id)["mesma_linha"] != JSON.true)
            throw Error("mesma_linha de " id " nao chegou serializada como JSON.true")
    }
    for id in ["imprimir", "uma_por_protocolo", "uma_por_conta"] {
        if CampoDaTela(paraTela, id).Has("mesma_linha")
            throw Error(id " nao deveria levar mesma_linha para a tela")
    }
    ConferirIgual(CampoDaTela(paraTela, "imprimir")["padrao"], 1
        , "o imprimir chega ativo para a tela")

    ; ─── O que o manifesto nao pode declarar ────────────────────────────────
    ; Um checkbox nao pode ser obrigatorio, e um campo que desliga nao pode ser
    ; obrigatorio: com ele desligado a execucao nunca seria possivel.
    EsperarValueError(() => ValidarManifestoMacro(Alterar("imprimir", "ligado_quando", ["inexistente"]))
        , "ligado_quando aponta para campo inexistente")
    ; Regente de texto e valido: so o dependente precisa ser checkbox.
    ValidarManifestoMacro(Alterar("imprimir", "ligado_quando", ["protocolos"]))
    EsperarValueError(() => ValidarManifestoMacro(Alterar("remessa", "desligado_quando", ["inexistente"]))
        , "desligado_quando aponta para campo inexistente")
    EsperarValueError(() => ValidarManifestoMacro(Alterar("remessa", "desligado_quando", ["remessa"]))
        , "desligado_quando aponta para ele mesmo")
    EsperarValueError(() => ValidarManifestoMacro(Alterar("data_entrega", "exige_quando", []))
        , "exige_quando do parametro deve ser lista nao vazia de ids")
    EsperarValueError(() => ValidarManifestoMacro(Alterar("remessa", "desligado_quando", "uma_por_protocolo"))
        , "desligado_quando do parametro deve ser lista nao vazia de ids")

    ; ─── Campo desligado por relacao pode ser obrigatorio ───────────────────
    ; Na definicao e legal: com o campo indicado preenchido, a tela desliga o
    ; dependente e o macro sabe ignorar o valor. Quem recusa o valor vazio e a
    ; regra do pedido, nao a do manifesto.
    manifestoObrigatorio := Obrigatorio("remessa")
    ValidarManifestoMacro(manifestoObrigatorio)
    if !ValidarParametrosMacro(manifestoObrigatorio, Map(
        "protocolos", "518974",
        "tipo", "Ambulatório",
        "remessa", "",
        "uma_por_protocolo", "true"))
        throw Error("Campo desligado por relacao foi exigido no pedido")
    EsperarValueError(() => ValidarParametrosMacro(manifestoObrigatorio, Map(
        "protocolos", "518974",
        "tipo", "Ambulatório",
        "remessa", "",
        "uma_por_protocolo", "false"))
        , "parametro obrigatorio ausente ou vazio")

    FileAppend("OK: manifesto_remessa_protocolo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

; Alteracoes numa copia do manifesto: o original continua servindo para as
; afirmacoes seguintes, e cada caso proibido parte do manifesto real.
Alterar(campo, chave, valor) {
    copia := ManifestoMacroRemessaProtocolo()
    for parametro in copia["parametros"] {
        if (parametro["id"] = campo)
            parametro[chave] := valor
    }
    return copia
}

Obrigatorio(campo) {
    copia := ManifestoMacroRemessaProtocolo()
    for parametro in copia["parametros"] {
        if (parametro["id"] = campo)
            parametro["obrigatorio"] := true
    }
    return copia
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: manifesto_remessa_protocolo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
