#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\vendor\JSON.ahk
#Include ..\..\lib\infra\validacao_catalogo.ahk
#Include ..\..\lib\infra\catalogo.ahk
#Include ..\..\lib\macros\parametros_manifesto.ahk
#Include ..\..\lib\macros\baixa_documentos\manifesto.ahk
#Include ..\..\lib\macros\remessa_protocolo\manifesto.ahk
#Include ..\..\lib\macros\protocolacao_documentos\manifesto.ahk
#Include ..\..\lib\macros\fechar_e_xml\manifesto.ahk
#Include ..\..\lib\macros\unir_remessas\manifesto.ahk
#Include ..\..\lib\macros\imprimir_relatorio_remessa\manifesto.ahk
#Include ..\..\lib\macros\cancelar_abrir_remessa\manifesto.ahk

probe_marcador := A_Temp "\Praxis\manifesto_dicas_minimos-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    ConferirDicaConfigurada(
        ManifestoMacroBaixaDocumentos(), "protocolos",
        Configuracao.DigitosProtocoloMin, "protocolo")
    ConferirDicaConfigurada(
        ManifestoMacroRemessaProtocolo(), "protocolos",
        Configuracao.DigitosProtocoloMin, "protocolo")
    ConferirDicaConfigurada(
        ManifestoMacroProtocolacaoDocumentos(), "remessas",
        Configuracao.DigitosRemessaMin, "remessa")
    ConferirDicaConfigurada(
        ManifestoMacroFecharEGerarXml(), "remessas",
        Configuracao.DigitosRemessaMin, "remessa")
    ConferirDicaConfigurada(
        ManifestoMacroUnirRemessas(), "remessas",
        Configuracao.DigitosRemessaMin, "remessa")
    ConferirDicaConfigurada(
        ManifestoMacroImprimirRelatorioRemessa(), "remessas",
        Configuracao.DigitosRemessaMin, "remessa")
    manifestoCancelarAbrir := ManifestoMacroCancelarEAbrirRemessa()
    ConferirDicaConfigurada(
        manifestoCancelarAbrir, "remessas",
        Configuracao.DigitosRemessaMin, "remessa")
    if (JoinTextos(manifestoCancelarAbrir["exige_ao_menos_um"], "|")
        != "cancelar_xml|abrir_remessa")
        throw Error("O manifesto de Cancelar & Abrir Remessa perdeu a regra de checkbox.")
    if !ValidarParametrosMacro(manifestoCancelarAbrir, Map(
        "remessas", "100001", "cancelar_xml", "true", "abrir_remessa", "false"))
        throw Error("O host recusou o modo somente cancelamento.")
    hostRecusouAmbos := false
    try ValidarParametrosMacro(manifestoCancelarAbrir, Map(
        "remessas", "100001", "cancelar_xml", "false", "abrir_remessa", "false"))
    catch ValueError as erro {
        hostRecusouAmbos := erro.What = "ValidarParametrosMacro"
    }
    if !hostRecusouAmbos
        throw Error("O host aceitou os dois checkboxes desmarcados.")
    grupoCancelarAbrir := CatalogoParaUI(
        MontarCatalogo([manifestoCancelarAbrir]))[1]["exige_ao_menos_um"]
    if (JoinTextos(grupoCancelarAbrir, "|") != "cancelar_xml|abrir_remessa")
        throw Error("O host nao projetou a regra de checkbox para a UI.")
    ConferirParametrosCompartilhados()

    FileAppend("OK: manifesto_dicas_minimos`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: manifesto_dicas_minimos")
ExitApp()

ExecutarMacroCancelarEAbrirRemessa(parametros) {
    return Map("categoria", "", "resumo", "")
}

ConferirDicaConfigurada(manifesto, id, minimo, sujeito) {
    macro := CatalogoParaUI(MontarCatalogo([manifesto]))[1]
    esperado := "Mínimo " minimo " dígitos por " sujeito "; separe por vírgula."
    for parametro in macro["parametros"] {
        if (parametro["id"] = id) {
            dica := parametro["dica"]
            if (Type(dica) != "String" || dica != esperado)
                throw Error("Dica divergente para " manifesto["id"]
                    ": recebido " dica ", esperado " esperado)
            return
        }
    }
    throw Error("Parametro ausente no catalogo: " id, "ConferirDicaConfigurada", id)
}

ConferirParametrosCompartilhados() {
    protocolos := Map(
        "id", "protocolos",
        "tipo", Configuracao.TipoParametroNumeros,
        "rotulo", "Protocolos",
        "dica", "Mínimo " Configuracao.DigitosProtocoloMin " dígitos por protocolo; separe por vírgula.",
        "obrigatorio", true
    )
    remessas := Map(
        "id", "remessas",
        "tipo", Configuracao.TipoParametroNumeros,
        "rotulo", "Remessas",
        "dica", "Mínimo " Configuracao.DigitosRemessaMin " dígitos por remessa; separe por vírgula.",
        "obrigatorio", true
    )
    remessasOrigem := Map(
        "id", "remessas",
        "tipo", Configuracao.TipoParametroNumeros,
        "rotulo", "Remessas de origem",
        "dica", "Mínimo " Configuracao.DigitosRemessaMin " dígitos por remessa; separe por vírgula.",
        "obrigatorio", true,
        "desligado_quando", ["usar_arquivo"]
    )
    dataEntregaExigeVencimento := Map(
        "id", "data_entrega",
        "mesma_linha", true,
        "tipo", Configuracao.TipoParametroData,
        "rotulo", "Data de entrega",
        "dica", "dd/mm/aaaa.",
        "obrigatorio", false,
        "exige_quando", ["data_vencimento"]
    )
    dataVencimentoExigeEntrega := Map(
        "id", "data_vencimento",
        "mesma_linha", true,
        "tipo", Configuracao.TipoParametroData,
        "rotulo", "Data de vencimento",
        "dica", "dd/mm/aaaa.",
        "obrigatorio", false,
        "exige_quando", ["data_entrega"]
    )
    dataEntregaAoFechar := Map(
        "id", "data_entrega",
        "mesma_linha", true,
        "tipo", Configuracao.TipoParametroData,
        "rotulo", "Data de entrega",
        "dica", "dd/mm/aaaa.",
        "obrigatorio", false,
        "so_quando_marcado", "fechar_remessa"
    )
    dataVencimentoAoFechar := Map(
        "id", "data_vencimento",
        "mesma_linha", true,
        "tipo", Configuracao.TipoParametroData,
        "rotulo", "Data de vencimento",
        "dica", "dd/mm/aaaa.",
        "obrigatorio", false,
        "so_quando_marcado", "fechar_remessa"
    )

    ConferirParametroExato(ManifestoMacroBaixaDocumentos(), "protocolos", protocolos)
    ConferirParametroExato(ManifestoMacroRemessaProtocolo(), "protocolos", protocolos)
    ConferirParametroExato(ManifestoMacroProtocolacaoDocumentos(), "remessas", remessas)
    ConferirParametroExato(ManifestoMacroFecharEGerarXml(), "remessas", remessas)
    ConferirParametroExato(ManifestoMacroUnirRemessas(), "remessas", remessasOrigem)
    for manifesto in [ManifestoMacroRemessaProtocolo(), ManifestoMacroUnirRemessas()] {
        ConferirParametroExato(manifesto, "data_entrega", dataEntregaExigeVencimento)
        ConferirParametroExato(manifesto, "data_vencimento", dataVencimentoExigeEntrega)
    }
    ConferirParametroExato(ManifestoMacroFecharEGerarXml(), "data_entrega", dataEntregaAoFechar)
    ConferirParametroExato(ManifestoMacroFecharEGerarXml(), "data_vencimento", dataVencimentoAoFechar)

    manifestoFechar := ManifestoMacroFecharEGerarXml()
    if (manifestoFechar["exige_ao_menos_um"].Length != 2
        || manifestoFechar["exige_ao_menos_um"][1] != "fechar_remessa"
        || manifestoFechar["exige_ao_menos_um"][2] != "gerar_xml")
        throw Error("Fechar e XML nao declarou o grupo de ao menos um checkbox")
    grupoTela := CatalogoParaUI(MontarCatalogo([manifestoFechar]))[1]["exige_ao_menos_um"]
    if (!(grupoTela is Array) || grupoTela.Length != 2
        || grupoTela[1] != "fechar_remessa" || grupoTela[2] != "gerar_xml")
        throw Error("O grupo de ao menos um checkbox nao chegou a UI")
}

ConferirParametroExato(manifesto, id, esperado) {
    for parametro in manifesto["parametros"] {
        if (parametro["id"] = id) {
            if !ValoresIguais(parametro, esperado)
                throw Error("Definição de parâmetro divergente: " manifesto["id"] " / " id)
            return
        }
    }
    throw Error("Parâmetro ausente: " manifesto["id"] " / " id)
}

ValoresIguais(obtido, esperado) {
    if (obtido is Map) {
        if !(esperado is Map)
            return false
        for chave, valor in obtido {
            if !esperado.Has(chave) || !ValoresIguais(valor, esperado[chave])
                return false
        }
        for chave in esperado {
            if !obtido.Has(chave)
                return false
        }
        return true
    }

    if (obtido is Array) {
        if !(esperado is Array) || (obtido.Length != esperado.Length)
            return false
        Loop obtido.Length {
            if !ValoresIguais(obtido[A_Index], esperado[A_Index])
                return false
        }
        return true
    }

    return (Type(obtido) = Type(esperado)) && (obtido = esperado)
}

ExecutarMacroBaixaDocumentos(parametros) {
}

ExecutarMacroRemessaProtocolo(parametros) {
}

ExecutarMacroProtocolacaoDocumentos(parametros) {
}

ExecutarMacroFecharEGerarXml(parametros) {
}

ExecutarMacroUnirRemessas(parametros) {
}

ExecutarMacroImprimirRelatorioRemessa(parametros) {
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: manifesto_dicas_minimos`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
