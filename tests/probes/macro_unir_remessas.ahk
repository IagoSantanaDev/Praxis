#Requires AutoHotkey v2.0
#SingleInstance Force

; Macro de unir remessas: mede a orquestracao sem MV. As quatro telas que o
; macro chama — relatorio personalizado, desvinculacao, manutencao de remessa,
; fechamento e XML — sao dubles aqui; o que o probe afirma e a ordem das
; chamadas, de onde vem o convenio, e quais itens saem com que rotulo e nivel.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\resultados.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\vendor\JSON.ahk
#Include ajudantes.ahk
#Include ..\..\lib\infra\validacao_catalogo.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\captura.ahk
#Include ..\..\lib\telas\ffcv_remessa\constantes.ahk
#Include ..\..\lib\telas\ffcv_remessa\auxiliares.ahk
#Include ..\..\lib\macros\relatorios_ffcv.ahk
#Include ..\..\lib\macros\regras_ffcv.ahk
#Include ..\..\lib\macros\eventos_impressao.ahk
#Include ..\..\lib\macros\unir_remessas\regras.ahk
#Include ..\..\lib\macros\unir_remessas\macro.ahk

probe_marcador := A_Temp "\Praxis\macro_unir_remessas-" A_ScriptHwnd ".txt"
probeXmlRaiz := A_Temp "\Praxis\XML"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

; O relatorio pessoal e dublado, mas o .csv e real: quem le o arquivo e o mesmo
; leitor que a producao usa, e assim a prova cobre a coluna da conta, a coluna
; do convenio e a deduplicacao — nao so a orquestracao.

probe_relatorios := []
probe_desvinculacoes := []
probe_insercoes := []
probe_fechamentos := []
probe_xmls := []
probe_csv := ""
probe_caminhoCsv := A_Temp "\Praxis\unir_remessas-" A_ScriptHwnd ".csv"
probe_fecha_tela := "nao_chamado"

GerarRelatorioPersonalizado(quantidadeDowns, rotuloRelatorio, textoGerador, nomeArquivo) {
    global probe_relatorios, probe_csv, probe_caminhoCsv
    probe_relatorios.Push(Map(
        "downs", quantidadeDowns,
        "rotulo", rotuloRelatorio,
        "texto", textoGerador,
        "nome", nomeArquivo
    ))
    if FileExist(probe_caminhoCsv)
        FileDelete(probe_caminhoCsv)
    FileAppend(probe_csv, probe_caminhoCsv, "UTF-8")
    return probe_caminhoCsv
}

DesvincularRemessa(convenio, competencia, remessa) {
    global probe_desvinculacoes
    probe_desvinculacoes.Push(Map(
        "convenio", convenio, "competencia", competencia, "remessa", remessa))
    return true
}

InserirContasNaRemessa(convenio, competencia, remessa, tipo, contas, imprimir
    , podeFechar := "", suprimirImpressao := "") {
    global probe_insercoes, probe_fecha_tela
    probe_insercoes.Push(Map(
        "convenio", convenio,
        "competencia", competencia,
        "remessa", remessa,
        "tipo", tipo,
        "contas", contas.Clone(),
        "imprimir", imprimir,
        "remessa_devolvida", "778001"
    ))
    ; A conta que comeca com 9 e a recusada, para o macro ter o que dizer dela.
    aceitas := []
    recusadas := []
    for conta in contas {
        if (SubStr(conta, 1, 1) = "9")
            recusadas.Push(Map("conta", conta, "motivo", "ja_inclusa"))
        else if (SubStr(conta, 1, 1) = "8")
            recusadas.Push(Map("conta", conta, "motivo", "outra_remessa"))
        else
            aceitas.Push(conta)
    }
    resultado := Map("aceitas", aceitas, "recusadas", recusadas, "remessa", "778001", "eventos", [])
    probe_insercoes[probe_insercoes.Length]["suprimir_impressao"] :=
        IsObject(suprimirImpressao) && suprimirImpressao(resultado)
    ; Quem decide se a tela fecha e o macro que chamou: o duble anota a resposta
    ; da politica, que e o que o probe confere.
    probe_fecha_tela := (podeFechar = "" || (IsObject(podeFechar) && podeFechar(resultado)))
    return resultado
}

FecharRemessa(remessa, dataEntrega, dataVencimento) {
    global probe_fechamentos
    probe_fechamentos.Push(Map("remessa", remessa
        , "entrega", dataEntrega, "vencimento", dataVencimento))
    return Map("remessa", remessa, "eventos", [])
}

GerarXmlTiss(remessa) {
    global probe_xmls
    probe_xmls.Push(remessa)
    return probeXmlRaiz "\" remessa ".xml"
}

; ─── A entrada do operador ─────────────────────────────────────────────────

ParametrosUnir(extras := "") {
    base := Map(
        "remessas", "518974, 518975",
        "tipo", "Ambulatório",
        "competencia", "10/2026",
        "convenio", "",
        "remessa", "",
        "data_entrega", "",
        "data_vencimento", ""
    )
    if IsObject(extras)
        for chave, valor in extras
            base[chave] := valor
    return base
}

; Monta o .csv que o relatorio pessoal devolveria. As linhas entram como
; (remessa, conta) ou (remessa, conta, convenio); o convenio que faltar herda
; 930, que e o valor medido nos dois relatorios.
DefinirRelatorioProbe(linhas) {
    global probe_csv, probe_caminhoCsv
        probe_csv := "CD_REMESSA;CD_CONVENIO;NM_CONVENIO;CD_REG_AMB;CONTA`r`n"
    for linha in linhas {
        remessa := linha[1]
        conta := linha[2]
        convenio := (linha.Length > 2) ? linha[3] : "930"
        probe_csv .= StrJoin([remessa, convenio, "BRADESCO", conta, conta], ";") "`r`n"
    }
    if FileExist(probe_caminhoCsv)
        FileDelete(probe_caminhoCsv)
    FileAppend(probe_csv, probe_caminhoCsv, "UTF-8")
}

ReiniciarProbe() {
    global probe_relatorios, probe_desvinculacoes, probe_insercoes
    global probe_fechamentos, probe_xmls, probe_fecha_tela
    global estado_execucao
    probe_relatorios := []
    probe_desvinculacoes := []
    probe_insercoes := []
    probe_fechamentos := []
    probe_xmls := []
    probe_fecha_tela := "nao_chamado"
    estado_execucao["itens"] := []
}

LinhaCsv(remessa, conta, convenio := "930") {
    return StrJoin([remessa, convenio, "BRADESCO", "01/10/2026", conta], ";")
}

StrJoin(partes, separador) {
    texto := partes[1]
    Loop (partes.Length - 1)
        texto .= separador partes[A_Index + 1]
    return texto
}

try {
    if !IniciarExecucao("macro_unir_remessas")
        throw Error("Nao iniciou execucao de probe")

    codigoMacro := FileRead(A_ScriptDir "\..\..\lib\macros\unir_remessas\macro.ahk", "UTF-8")
    if InStr(codigoMacro, "TextoUnirRemessasDesvincularManual")
        throw Error("O macro ainda emite o aviso manual de desvinculacao")

    ; ─── A lista de remessas ───────────────────────────────────────────────
    minimoRemessa := Configuracao.DigitosRemessaMin
    remessaNoMinimo := SubStr("12345678901234567890", 1, minimoRemessa)
    remessaComZero := "0" remessaNoMinimo
    if (ListaDeRemessas(
        " " remessaComZero " , " remessaNoMinimo ", ").Length != 2)
        throw Error("A lista de remessas perdeu Trim ou texto")
    EsperarValueErrorContexto(
        () => ListaDeRemessas(remessaNoMinimo " , " remessaNoMinimo),
        "A lista contém remessa repetida (recebido: " DescreverValorRecusado(remessaNoMinimo) ")",
        "ListaDeRemessas",
        remessaNoMinimo,
        true
    )
    EsperarValueErrorContexto(
        () => ListaDeRemessas(" , , "),
        "Informe ao menos uma remessa (recebido: " DescreverValorRecusado(" , , ") ")",
        "ListaDeRemessas",
        " , , ",
        true
    )
    EsperarValueErrorContexto(
        () => ListaDeRemessas("527735A"),
        "Remessa deve conter somente dígitos e no mínimo " minimoRemessa " dígitos (recebido: " DescreverValorRecusado("527735A") ")",
        "ListaDeRemessas",
        "527735A",
        true
    )
    remessaCurta := SubStr("12345678901234567890", 1, minimoRemessa - 1)
    EsperarValueErrorContexto(
        () => ListaDeRemessas(remessaCurta),
        "Remessa deve conter somente dígitos e no mínimo " minimoRemessa " dígitos (recebido: " DescreverValorRecusado(remessaCurta) ")",
        "ListaDeRemessas",
        remessaCurta,
        true
    )
    if (ListaDeRemessas("000" remessaNoMinimo)[1] != "000" remessaNoMinimo)
        throw Error("A lista de remessas perdeu zeros a esquerda")

    ; ─── Competencia ───────────────────────────────────────────────────────
    if (ValidarCompetenciaUnir(" 10/2026 ") != "10/2026")
        throw Error("A competencia perdeu Trim ou texto")
    EsperarValueError(() => ValidarCompetenciaUnir("10/20260"), "deve vir como mm/aaaa")
    EsperarValueError(() => ValidarCompetenciaUnir(""), "Informe a competência")

    ; ─── Tipo de conta ─────────────────────────────────────────────────────
    if (ChaveTipoContaUnir("Ambulatório") != "ambulatorio"
        || ChaveTipoContaUnir("Emergência") != "emergencia"
        || ChaveTipoContaUnir("Internamento") != "internamento")
        throw Error("O rotulo do formulario nao virou chave da tela")
    EsperarValueError(() => ChaveTipoContaUnir("Hospitalar"), "Tipo de conta fora do contrato")

    ; ─── A tabela de relatorio, compartilhada com o outro macro ────────────
    ambulatorial := RegraUnirRemessas("ambulatorio")
    if (ambulatorial["downs"] != 121
        || ambulatorial["nome_arquivo"] != "unir_remessas_ambulatorial"
        || ambulatorial["coluna_conta"] != "CD_REG_AMB"
        || ambulatorial["coluna_convenio"] != "CD_CONVENIO")
        throw Error("A regra do ambulatorial divergiu dos valores medidos")
    hospitalar := RegraUnirRemessas("internamento")
    if (hospitalar["downs"] != 177
        || hospitalar["nome_arquivo"] != "unir_remessas_hospitalar"
        || hospitalar["coluna_conta"] != "CONTA"
        || hospitalar["coluna_convenio"] != "")
        throw Error("A regra do internamento divergiu dos valores medidos")
    ; O mesmo relatorio que o macro de protocolacao le.
    if (RegraUnirRemessas("emergencia")["rotulo"] != ambulatorial["rotulo"])
        throw Error("Emergencia nao le o relatorio ambulatorial")
    ; O nome do arquivo e por tipo de conta: um nao sobrescreve o .csv do outro.
    if (RegraUnirRemessas("emergencia")["nome_arquivo"] != "unir_remessas_emergencia")
        throw Error("Emergencia e ambulatorial dividem o nome do arquivo")

    ; ─── O convenio: do relatorio, do formulario, ou recusado ──────────────
    ; Um unico convenio na coluna do relatorio.
    DefinirRelatorioProbe([["518974", "13268779"], ["518975", "13274387"]])
    convenioLido := ConvenioPorRemessa(
        LerContasPorRemessa(probe_caminhoCsv, "CD_REG_AMB")
        , LerLinhasCsv(probe_caminhoCsv), "CD_CONVENIO")
    if (convenioLido["precisa_do_formulario"] || convenioLido["convenio"] != "930")
        throw Error("O convenio nao veio da coluna do relatorio: " convenioLido["convenio"])

    ; Dois convenios diferentes: recusa antes de tocar no MV, com os dois
    ; numeros na mensagem.
    DefinirRelatorioProbe([["518974", "13268779", "930"], ["518975", "13274387", "935"]])
    recusaConvenio := false
    try {
        ConvenioPorRemessa(
            LerContasPorRemessa(probe_caminhoCsv, "CD_REG_AMB")
            , LerLinhasCsv(probe_caminhoCsv), "CD_CONVENIO")
    } catch ValueError as erro {
        recusaConvenio := true
        if !InStr(erro.Message, "930") || !InStr(erro.Message, "935")
            throw Error("A recusa dos dois convenios nao nomeou os dois: " erro.Message)
    }
    if !recusaConvenio
        throw Error("Dois convenios diferentes nao foram recusados")

    ; Hospitalar nao tem coluna: o convenio vem do formulario e e exigido.
    convenioDoFormulario := ConvenioPorRemessa(Map(), Map(), "")
    if !convenioDoFormulario["precisa_do_formulario"]
        throw Error("A coluna vazia deveria exigir convenio do formulario")
    if (ValidarConvenioDoFormulario("930", "internamento") != "930")
        throw Error("O convenio do formulario perdeu Trim ou texto")
    EsperarValueError(() => ValidarConvenioDoFormulario("", "internamento")
        , "exige o número do convênio")
    EsperarValueError(() => ValidarConvenioDoFormulario("ABC", "internamento")
        , "exige o número do convênio")

    ; ─── Retencao de CSVs de Unir Remessas ──────────────────────────────────
    TestarPodarRelatoriosUnirRemessas()

    ; ─── A orquestracao ────────────────────────────────────────────────────
    ; Caminho feliz ambulatorial: relatorio, duas desvinculacoes na ordem
    ; digitada, uma insercao so com todas as contas, e — sem datas — nada de
    ; fechamento nem XML.
    ReiniciarProbe()
    DefinirRelatorioProbe([
        ["518974", "13268779", "930"],
        ["518974", "13274390", "930"],
        ["518975", "13274400", "930"]
    ])
    ExecutarMacroUnirRemessas(ParametrosUnir())

    if (probe_relatorios.Length != 1)
        throw Error("O relatorio nao foi pedido uma vez")
    if (probe_relatorios[1]["rotulo"] != ambulatorial["rotulo"]
        || probe_relatorios[1]["nome"] != "unir_remessas_518974_518975"
        || probe_relatorios[1]["texto"] != "518974, 518975")
        throw Error("O relatorio nao recebeu a lista como o operador digitou")

    if (probe_desvinculacoes.Length != 2)
        throw Error("Desvinculou " probe_desvinculacoes.Length " remessas em vez de 2")
    if (probe_desvinculacoes[1]["remessa"] != "518974"
        || probe_desvinculacoes[2]["remessa"] != "518975")
        throw Error("A desvinculacao saiu fora da ordem digitada")
    if (probe_desvinculacoes[1]["convenio"] != "930"
        || probe_desvinculacoes[1]["competencia"] != "10/2026")
        throw Error("A desvinculacao nao recebeu o convenio do relatorio e a competencia")

    if (probe_insercoes.Length != 1)
        throw Error("Inseriu em " probe_insercoes.Length " chamadas em vez de uma")
    if (probe_insercoes[1]["contas"].Length != 3)
        throw Error("A insercao nao recebeu as tres contas")
    if (probe_insercoes[1]["contas"][1] != "13268779")
        throw Error("A insercao nao guardou a ordem das contas")
    if (probe_insercoes[1]["competencia"] != ""
        || probe_insercoes[1]["imprimir"] != true
        || probe_insercoes[1]["remessa"] != "")
        throw Error("A insercao nao foi sem competencia, sempre imprimindo e em remessa nova")

    if (probe_fechamentos.Length || probe_xmls.Length)
        throw Error("Fechou ou gerou XML sem data de entrega")
    if probe_insercoes[1]["suprimir_impressao"]
        throw Error("Sem data de entrega, a impressao original nao deveria ser suprimida")
    ; Sem data de entrega a tela da Manutencao fica aberta para conferencia.
    if (probe_fecha_tela !== false)
        throw Error("Sem data de entrega a tela deveria ficar aberta")

    ; ─── Com datas, e a remessa barrada ────────────────────────────────────
    ; Uma conta recusada vira item exige_acao/aviso e barra o fechamento: XML
    ; de remessa incompleta desvia o rastreio do hospital.
    ReiniciarProbe()
    DefinirRelatorioProbe([
        ["518974", "812345", "930"],
        ["518975", "13274400", "930"]
    ])
    ExecutarMacroUnirRemessas(ParametrosUnir(Map(
        "data_entrega", "01/10/2026", "data_vencimento", "30/10/2026")))

    if (probe_fechamentos.Length || probe_xmls.Length)
        throw Error("Remessa com conta recusada foi fechada e gerou XML")
    ; A recusa que exige acao segura a tela: o operador precisa conferir.
    if (probe_fecha_tela !== false)
        throw Error("Remessa barrada não deveria fechar a tela")
    if probe_insercoes[1]["suprimir_impressao"]
        throw Error("Com recusa que exige acao, a impressao do FFCV deve ser preservada")
    itens := ItensAcumulados()
    if (itens.Length != 3)
        throw Error("A remessa barrada nao registrou os itens esperados: " itens.Length)

    ; ─── Sem recusa, fecha e gera XML uma vez ──────────────────────────────
    ReiniciarProbe()
    DefinirRelatorioProbe([
        ["518974", "13268779", "930"],
        ["518975", "13274400", "930"]
    ])
    ExecutarMacroUnirRemessas(ParametrosUnir(Map(
        "data_entrega", "01/10/2026", "data_vencimento", "30/10/2026")))

    if (probe_fechamentos.Length != 1 || probe_xmls.Length != 1)
        throw Error("Sem recusa, deveria fechar e gerar XML uma vez")
    if (probe_fechamentos[1]["remessa"] != "778001")
        throw Error("Fechou outra remessa que nao a de destino")
    ; Remessa limpa e com datas: a tela fecha.
    if (probe_fecha_tela !== true)
        throw Error("Remessa limpa com datas deveria fechar a tela")
    if !probe_insercoes[1]["suprimir_impressao"]
        throw Error("Com datas e sem recusa que exige acao, a impressao do FFCV deveria ser suprimida")

    ; ─── Internamento exige o convenio do formulario ───────────────────────
    ReiniciarProbe()
    DefinirRelatorioProbe([["518974", "13268779"]])
    recusaSemConvenio := false
    try {
        ExecutarMacroUnirRemessas(ParametrosUnir(Map("tipo", "Internamento")))
    } catch ValueError as erro {
        recusaSemConvenio := true
        if !InStr(erro.Message, "convênio")
            throw Error("A recusa nao nomeou o convenio: " erro.Message)
    }
    if !recusaSemConvenio
        throw Error("Internamento seguiu sem convenio no formulario")
    if (probe_desvinculacoes.Length)
        throw Error("A recusa do convenio aconteceu depois de mexer no FFCV")

    ; ─── Remessa sem conta vira aviso e o lote segue ────────────────────────
    ReiniciarProbe()
    DefinirRelatorioProbe([["518974", "13268779"]])
    resultado := ExecutarMacroUnirRemessas(ParametrosUnir())
    if (probe_insercoes.Length != 1 || probe_insercoes[1]["contas"].Length != 1)
        throw Error("A remessa sem conta deveria ser avisada, nao travar o lote")
    if (resultado["categoria"] != Configuracao.CategoriaOkComAvisos)
        throw Error("O aviso da remessa vazia nao elevou a categoria")

    if (CategoriaDoLote() != Configuracao.CategoriaOkComAvisos)
        throw Error("A categoria nao leu os itens acumulados")

    ; Na falha, eventos de origem precisam manter número e a remessa nova fica
    ; na primeira coluna, com as origens associadas.
    ReiniciarProbe()
    ZerarDiario()
    RegistrarFato("contas_desvinculadas", Map("remessa", "518974", "quantidade", 61))
    RegistrarFato("remessa_excluida", Map("remessa", "518974"))
    RegistrarFato("remessa_salva", Map("remessa", "518974"))
    RegistrarFato("remessa_criada", Map("remessa", "778001"))
    RegistrarFato("remessa_salva", Map("remessa", "778001"))
    ConverterFatosDoDiarioUnirRemessas(["518974"])
    itens := ItensAcumulados()
    if (itens.Length != 3
        || itens[1]["rotulo"] != "— | 518974"
        || itens[1]["mensagem"] != "61 conta(s) desvinculada(s)."
        || itens[2]["rotulo"] != "— | 518974"
        || itens[2]["mensagem"] != "Remessa excluída."
        || itens[3]["rotulo"] != "778001 | 518974")
        throw Error("Conversor de fatos perdeu origem ou remessa atual")

    ZerarDiario()
    ReiniciarProbe()
    RegistrarFato("remessa_excluida", Map("remessa", "518974"))
    ConverterFatosDoDiarioUnirRemessas(["518974"])
    if (ItensAcumulados().Length != 0)
        throw Error("A exclusao sem salvamento confirmado foi exibida")

    ZerarDiario()
    ReiniciarProbe()
    RegistrarFato("remessa_salva", Map("remessa", "518974"))
    ConverterFatosDoDiarioUnirRemessas(["518974"])
    if (ItensAcumulados().Length != 0)
        throw Error("O salvamento foi exibido sem uma exclusao confirmada")

    ZerarDiario()
    ReiniciarProbe()
    RegistrarFato("tiss_sem_registros", Map("remessa", "778001"))
    ConverterFatosDoDiarioUnirRemessas(["518974"])
    itens := ItensAcumulados()
    if (itens.Length != 1
        || itens[1]["rotulo"] != "778001 | 518974"
        || itens[1]["nivel"] != Configuracao.NivelItemAviso
        || itens[1]["mensagem"] != Configuracao.TextoRemessaXmlSemRegistros)
        throw Error("Conversor de falhas perdeu aviso TISS sem registros")

    FileAppend("OK: macro_unir_remessas`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    EncerrarExecucao("erro")
}

ExitApp(0)

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: macro_unir_remessas`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

TestarPodarRelatoriosUnirRemessas() {
    pasta := A_Temp "\Praxis\retencao-unir-remessas-" A_ScriptHwnd
    DirCreate(pasta)
    Loop 7 {
        caminho := pasta "\unir_remessas_" A_Index ".csv"
        FileAppend("csv " A_Index, caminho, "UTF-8")
        FileSetTime("202601010000" Format("{:02}", A_Index), caminho, "M")
    }
    caminhoMaiusculo := pasta "\UNIR_REMESSAS_8.CSV"
    FileAppend("csv 8", caminhoMaiusculo, "UTF-8")
    FileSetTime("20260101000008", caminhoMaiusculo, "M")
    FileAppend("csv externo", pasta "\relatorio_externo.csv", "UTF-8")
    FileAppend("texto externo", pasta "\unir_remessas_backup.txt", "UTF-8")

    caminhoAtual := pasta "\unir_remessas_1.csv"
    PodarRelatoriosUnirRemessas(
        caminhoAtual, Configuracao.LimiteRelatoriosUnirRemessasRetidos)

    if (ContarCsvsUnirRemessas(pasta) != 5)
        throw Error("A retencao nao deixou exatamente cinco CSVs de Unir Remessas")
    if !FileExist(caminhoAtual)
        throw Error("A retencao removeu o CSV gerado na rodada atual")
    if FileExist(pasta "\unir_remessas_2.csv")
        throw Error("A retencao nao removeu o CSV mais antigo elegivel")
    if FileExist(pasta "\unir_remessas_3.csv")
        throw Error("A retencao nao removeu o segundo CSV mais antigo elegivel")
    if FileExist(pasta "\unir_remessas_4.csv")
        throw Error("A retencao nao removeu o terceiro CSV mais antigo elegivel")
    Loop 3 {
        caminho := pasta "\unir_remessas_" (A_Index + 4) ".csv"
        if !FileExist(caminho)
            throw Error("A retencao removeu um CSV mais recente: " caminho)
    }
    if !FileExist(caminhoMaiusculo)
        throw Error("A retencao nao reconheceu nome CSV iniciado pelo prefixo sem diferenciar caixa")
    if !FileExist(pasta "\relatorio_externo.csv")
        throw Error("A retencao removeu CSV sem o prefixo unir_remessas")
    if !FileExist(pasta "\unir_remessas_backup.txt")
        throw Error("A retencao incluiu arquivo que nao e CSV")
    if !ArquivoEhCsvUnirRemessas("unir_remessas_extra.csv", "csv")
        throw Error("A retencao recusou arquivo CSV com o prefixo")
    if !ArquivoEhCsvUnirRemessas("UNIR_REMESSAS_extra.CSV", "CSV")
        throw Error("A retencao diferenciou caixa no prefixo ou na extensao")
    if ArquivoEhCsvUnirRemessas("relatorio_unir_remessas.csv", "csv")
        throw Error("A retencao aceitou prefixo que nao inicia o nome")

    DirDelete(pasta, true)
}
