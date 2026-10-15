#Requires AutoHotkey v2.0
#SingleInstance Force

; Manifesto do macro de remessa por protocolo. O que importa aqui nao e a
; lista de campos, e as quatro relacoes entre eles: o par de datas, o
; desligamento do Imprimir por data, a forca do Imprimir pelo checkbox e o
; desligamento de Remessa e Competencia pelo mesmo checkbox. Um id apontado
; errado aqui vira campo que nunca desliga e nunca exige, que e falha silenciosa.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\infra\validacao_catalogo.ahk
#Include ..\..\lib\macros\remessa_protocolo\regras.ahk
#Include ..\..\lib\macros\remessa_protocolo\macro.ahk
#Include ..\..\lib\macros\remessa_protocolo\manifesto.ahk

; Dublês das quatro telas que o macro chama. O manifesto nao abre MV, e quem
; mede aqui e o contrato do formulario; a orquestracao e do outro probe.
BaixarProtocolo(protocolo, coletarContas := true, notificarUI := true) {
    return []
}

InserirContasNaRemessa(convenio, competencia, remessa, tipo, contas, imprimir) {
    return Map("aceitas", contas, "recusadas", [], "remessa", "551")
}

FecharRemessa(remessa, dataEntrega, dataVencimento) {
    return remessa
}

GerarXmlTiss(remessa) {
    return "C:\Documentos\Praxis\XML\" remessa ".xml"
}

RecusaDaConta(motivo) {
    return Map("nivel", Configuracao.NivelItemAviso, "texto", motivo)
}

FFCV_REMESSA_TIPO_CODIGO := Map("ambulatorio", "3", "emergencia", "1", "internamento", "2")
FFCV_REMESSA_TIPO_COMBO := FFCV_REMESSA_TIPO_CODIGO

probe_marcador := A_Temp "\Praxis\manifesto_remessa_protocolo-" A_ScriptHwnd ".txt"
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

campo(manifesto, id) {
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
    ; O rotulo do formulario e o que a tela traduz; nenhum rotulo pode ser o do
    ; combo da tela, que sao outros.
    for rotulo in campo(manifesto, "tipo")["opcoes"] {
        if ChaveTipoContaRemessa(rotulo) = ""
            throw Error("Opcao sem chave: " rotulo)
    }

    ; ─── O par de datas ────────────────────────────────────────────────────
    ConferirIgual(campo(manifesto, "data_entrega")["exige_quando"], ["data_vencimento"]
        , "a entrega exige o vencimento")
    ConferirIgual(campo(manifesto, "data_vencimento")["exige_quando"], ["data_entrega"]
        , "o vencimento exige a entrega")
    ConferirIgual(campo(manifesto, "data_vencimento")["mesma_linha"], true
        , "as duas datas na mesma linha")

    ; ─── O Imprimir: desligado por data e forcado pelo checkbox ─────────────
    imprimir := campo(manifesto, "imprimir")
    ConferirIgual(imprimir["desligado_quando"], ["data_entrega", "data_vencimento"]
        , "qualquer das duas datas desliga o imprimir")
    ConferirIgual(imprimir["ligado_quando"], "uma_por_protocolo"
        , "o checkbox forca o imprimir")

    ; ─── Remessa e Competencia somem com o checkbox ────────────────────────
    for id in ["remessa", "competencia"]
        ConferirIgual(campo(manifesto, id)["desligado_quando"], ["uma_por_protocolo"]
            , id " desliga com uma remessa por protocolo")

    ; ─── O que o manifesto nao pode declarar ────────────────────────────────
    ; Um checkbox nao pode ser obrigatorio, e um campo que desliga nao pode ser
    ; obrigatorio: com ele desligado a execucao nunca seria possivel.
    EsperarValueError(() => ValidarManifestoMacro(Alterar("imprimir", "ligado_quando", "protocolos"))
        , "ligado_quando so pode apontar para um checkbox")
    EsperarValueError(() => ValidarManifestoMacro(Alterar("remessa", "desligado_quando", ["inexistente"]))
        , "desligado_quando aponta para campo inexistente")
    EsperarValueError(() => ValidarManifestoMacro(Alterar("remessa", "desligado_quando", ["remessa"]))
        , "desligado_quando aponta para ele mesmo")
    EsperarValueError(() => ValidarManifestoMacro(Alterar("data_entrega", "exige_quando", []))
        , "exige_quando do parametro deve ser lista nao vazia de ids")
    EsperarValueError(() => ValidarManifestoMacro(Alterar("remessa", "desligado_quando", "uma_por_protocolo"))
        , "desligado_quando do parametro deve ser lista nao vazia de ids")
    EsperarValueError(() => ValidarManifestoMacro(Obrigatorio("remessa"))
        , "parametro obrigatorio nao pode depender de outro campo")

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