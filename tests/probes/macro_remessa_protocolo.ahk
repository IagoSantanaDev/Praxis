#Requires AutoHotkey v2.0
#SingleInstance Force

; Macro de remessa por protocolo: mede a orquestracao sem MV. As tres telas que
; o macro chama — baixa, manutencao de remessa, fechamento e XML — sao dublês
; aqui; o que o probe afirma e a ordem das chamadas, quem recebe o que, e quais
; itens saem com que rotulo e que nivel.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\resultados.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\captura.ahk
#Include ..\..\lib\telas\ffcv_remessa\constantes.ahk
#Include ..\..\lib\telas\ffcv_remessa\auxiliares.ahk
#Include ..\..\lib\macros\regras_ffcv.ahk
#Include ..\..\lib\macros\eventos_impressao.ahk
#Include ..\..\lib\macros\remessa_protocolo\regras.ahk
#Include ..\..\lib\macros\remessa_protocolo\macro.ahk

probe_marcador := A_Temp "\Praxis\macro_remessa_protocolo-" A_ScriptHwnd ".txt"
probeXmlRaiz := A_Temp "\Praxis\XML"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

probe_baixadas := Map()
probe_insercoes := []
probe_fechamentos := []
probe_eventos_impressao_insercao := []
probe_eventos_impressao_fechamento := []
probe_xmls := []
probe_ordem := []
probe_competencia_criada := false
probe_raiz_log := A_Temp "\Praxis\macro-remessa-log-" A_ScriptHwnd

; A baixa devolve o que a rodada montou. `probe_baixadas` mapeia protocolo para
; a lista de linhas, e o que faltar vira linha vazia — o macro tem de aguentar.
; `probe_eventos_baixa` mapeia protocolo para os eventos devolvidos; sem ele a
; duble responde lista vazia, que e o caso comum.
BaixarProtocolo(protocolo, coletarContas := true) {
    global probe_baixadas, probe_eventos_baixa, probe_ordem
    probe_ordem.Push("baixa:" protocolo)
    linhas := probe_baixadas.Has(protocolo) ? probe_baixadas[protocolo].Clone() : []
    eventos := probe_eventos_baixa.Has(protocolo) ? probe_eventos_baixa[protocolo].Clone() : []
    return Map("resultado", linhas, "eventos", eventos)
}

InserirContasNaRemessa(convenio, competencia, remessa, tipo, contas, imprimir
    , podeFechar := "", suprimirImpressao := "") {
    global probe_insercoes, probe_ordem, probe_eventos_impressao_insercao
    global probe_competencia_criada
    numero := probe_insercoes.Length + 1
    remessaCriada := "55" numero
    probe_ordem.Push("montar:" remessaCriada)
    probe_insercoes.Push(Map(
        "convenio", convenio,
        "competencia", competencia,
        "remessa", remessa,
        "tipo", tipo,
        "contas", contas,
        "imprimir", imprimir,
        "remessa_devolvida", remessaCriada
    ))
    if (remessa = "" || probe_competencia_criada)
        RegistrarFato("remessa_criada", Map("remessa", remessaCriada))
    RegistrarFato("remessa_salva", Map("remessa", remessaCriada))
    ; Contas iniciadas por 8 exigem acao; as iniciadas por 9 ja estao inclusas.
    aceitas := []
    recusadas := []
    for conta in contas {
        if (SubStr(conta, 1, 1) = "8")
            recusadas.Push(Map("conta", conta, "motivo", "outra_remessa"))
        else if (SubStr(conta, 1, 1) = "9")
            recusadas.Push(Map("conta", conta, "motivo", "ja_inclusa"))
        else
            aceitas.Push(conta)
    }
    resultado := Map("aceitas", aceitas, "recusadas", recusadas
        , "remessa", remessaCriada, "eventos", probe_eventos_impressao_insercao.Clone()
        , "competencia_criada", probe_competencia_criada)
    probe_insercoes[probe_insercoes.Length]["suprimir_impressao"] :=
        IsObject(suprimirImpressao) && suprimirImpressao(resultado)
    ; O probe nao fecha a tela; o que interessa e que a politica foi recebida.
    if IsObject(podeFechar)
        podeFechar(resultado)
    return resultado
}

FecharRemessa(remessa, dataEntrega, dataVencimento) {
    global probe_fechamentos, probe_ordem, probe_eventos_impressao_fechamento
    probe_ordem.Push("fechar:" remessa)
    probe_fechamentos.Push(Map("remessa", remessa
        , "entrega", dataEntrega, "vencimento", dataVencimento))
    return Map("remessa", remessa
        , "eventos", probe_eventos_impressao_fechamento.Clone())
}

GerarXmlTiss(remessa) {
    global probe_xmls, probe_ordem
    probe_ordem.Push("xml:" remessa)
    probe_xmls.Push(remessa)
    return probeXmlRaiz "\" remessa ".xml"
}

Linha(protocolo, conta, convenio, devolvido := 0) {
    return Map("protocolo", protocolo, "conta", conta
        , "convenio", convenio, "devolvido", devolvido, "recebido", 1)
}

ConferirIgual(obtido, esperado, contexto) {
    if (obterTexto(obtido) != obterTexto(esperado))
        throw Error("Divergencia em " contexto ": obtido " obterTexto(obtido)
            , ", esperado " obterTexto(esperado))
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

; Atribuir direto dentro do `try` criaria uma variavel local que sombreia o
; global, e o duplo da baixa passaria a devolver sempre vazio sem erro nenhum.
; A execucao anterior precisa ser encerrada: IniciarExecucao devolve falso e
; nao limpa nada quando o estado ja e "rodando", e os itens do cenario anterior
; ficariam no fim do proximo. E o duplo da baixa precisa de uma variavel global
; de verdade — atribuir direto aqui criaria uma local que a sombrearia.
PrepararColeta(coleta) {
    global probe_baixadas, probe_insercoes, probe_fechamentos, probe_xmls, probe_ordem
    global probe_eventos_baixa, probe_raiz_log
    global probe_eventos_impressao_insercao, probe_eventos_impressao_fechamento
    global probe_competencia_criada
    if (EstadoAtual() = Configuracao.EstadoRodando)
        EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("macro_remessa_protocolo")
        throw Error("A execucao de teste nao iniciou")
    ; A conta inserida virou linha de arquivo, entao o log precisa existir: sem
    ; ele o `Registrar` cala e o probe nao teria onde olhar. O nome do arquivo
    ; vem do id da execucao, entao so pode chamar depois de `IniciarExecucao`.
    IniciarRegistroNaPasta(probe_raiz_log)
    probe_baixadas := coleta
    probe_eventos_baixa := Map()
    probe_insercoes := []
    probe_fechamentos := []
    probe_eventos_impressao_insercao := []
    probe_eventos_impressao_fechamento := []
    probe_xmls := []
    probe_ordem := []
    probe_competencia_criada := false
}

itensComRotulo(rotulo) {
    encontrados := []
    for item in ItensAcumulados() {
        if item["rotulo"] = rotulo
            encontrados.Push(item)
    }
    return encontrados
}

try {
    ; ─── Um protocolo, convenio unico, sem data ──────────────────────────────
    ; O caminho mais curto: um protocolo, contas do mesmo convenio, sem data de
    ; entrega. Nada fecha, nada gera XML, e a remessa criada entra no item.
    PrepararColeta(Map("99887766", [
        Linha("99887766", "55667788", "7788"),
        Linha("99887766", "55667799", "7788")
    ]))

    resultado := ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Ambulatório",
        "remessa", "",
        "competencia", "",
        "data_entrega", "",
        "data_vencimento", "",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    ConferirIgual(probe_insercoes.Length, 1, "uma chamada de insercao")
    ConferirIgual(probe_insercoes[1]["convenio"], "7788", "o convenio predominante alimenta a tela")
    ConferirIgual(probe_insercoes[1]["contas"], ["55667788", "55667799"]
        , "as contas vao no texto, nao as linhas")
    ConferirIgual(probe_insercoes[1]["imprimir"], true, "imprimir chega a tela")
    itens := itensComRotulo("551 | 99887766")
    ConferirIgual(itens.Length, 1, "so o resumo da remessa; a conta inserida foi para o arquivo")
    ConferirIgual(itens[1]["nivel"], Configuracao.NivelItemInformativo, "o resumo e informativo")
    fatos := FatosDoDiario()
    ConferirIgual(fatos.Length, 2, "criação numerada e salvamento entram no diário uma vez")
    ConferirIgual(fatos[1]["remessa"], "551", "fato de criação traz número da remessa")
    ConferirIgual(fatos[1]["protocolo"], "99887766", "fato herda protocolo do grupo")
    ConferirIgual(fatos[2]["remessa"], "551", "fato de salvamento traz número da remessa")
    ConferirIgual(fatos[2]["protocolo"], "99887766", "fato de salvamento herda protocolo")
    RegistrarFato("remessa_criada", Map("remessa", "552"))
    RegistrarFato("conta_inserida", Map("remessa", "552", "quantidade", 12))
    RegistrarFato("tiss_sem_registros", Map("remessa", "553", "protocolo", "99887766"))
    ConverterFatosDoDiarioRemessaProtocolo()
    fatosDaRemessaConcluida := 0
    itemParcialCriado := false
    itemParcialInserido := false
    for item in ItensAcumulados() {
        if (item["rotulo"] = "551 | 99887766"
            && (item["mensagem"] = "Remessa criada." || item["mensagem"] = "Remessa salva."))
            fatosDaRemessaConcluida += 1
        if (item["rotulo"] = "552 | —" && item["mensagem"] = "Remessa criada.")
            itemParcialCriado := true
        if (item["rotulo"] = "552 | —" && item["mensagem"] = "12 conta(s) inserida(s) até a falha.")
            itemParcialInserido := true
    }
    ConferirIgual(fatosDaRemessaConcluida, 0, "conversor omite fatos da remessa salva")
    ConferirIgual(itemParcialCriado && itemParcialInserido, true
        , "conversor mantém os fatos da remessa que falhou antes de salvar")
    avisoSemRegistros := false
    for item in ItensAcumulados() {
        if (item["rotulo"] = "553 | 99887766"
            && item["nivel"] = Configuracao.NivelItemAviso
            && item["mensagem"] = Configuracao.TextoRemessaXmlSemRegistros)
            avisoSemRegistros := true
    }
    ConferirIgual(avisoSemRegistros, true
        , "conversor mantém aviso TISS sem registros por remessa e protocolo")
    ; A conta inserida e linha de arquivo, e nao item: o probe tem de achar o
    ; texto no log para provar que ela nao sumiu do registro.
    conteudo := FileRead(CaminhoLogAtual())
    ConferirIgual(InStr(conteudo, "Conta 55667788 inserida na remessa.") > 0, true
        , "a conta inserida ficou no arquivo")
    ConferirIgual(InStr(conteudo, "Conta 55667799 inserida na remessa.") > 0, true
        , "a segunda conta inserida tambem")
    ConferirIgual(probe_fechamentos.Length, 0, "sem data nao fecha remessa")
    ConferirIgual(probe_xmls.Length, 0, "sem data nao gera xml")

    itens := itensComRotulo("551 | 99887766")
    ConferirIgual(resultado["categoria"], Configuracao.CategoriaOk, "sem aviso a categoria e ok")

    ; ─── Convênio diferente vira exige ação e barra o fechamento ───────────────
    PrepararColeta(Map("99887766", [
        Linha("99887766", "55667788", "7788"),
        Linha("99887766", "55667799", "9900")
    ]))

    resultado := ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Emergência",
        "remessa", "",
        "competencia", "",
        "data_entrega", "01/02/2026",
        "data_vencimento", "10/02/2026",
        "imprimir", "false",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    ConferirIgual(probe_insercoes[1]["contas"], ["55667788"]
        , "so o convenio predominante entra na remessa")
    ; O aviso de convênio diferente fica sob a remessa que foi criada, com o
    ; protocolo de origem preservado no segundo campo.
    itens := ItensAcumulados()
    if (itens[1]["rotulo"] != "551 | 99887766")
        throw Error("O aviso de convenio diferente ficou fora da remessa")
    niveis := []
    for item in itens
        niveis.Push(item["nivel"])
    ConferirIgual(niveis, [Configuracao.NivelItemAviso
        , Configuracao.NivelItemInformativo, Configuracao.NivelItemInformativo
        , Configuracao.NivelItemInformativo]
        , "convênio diferente (aviso), resumo, fechada e XML (informativo); nenhum bloqueia")
    ConferirIgual(probe_fechamentos.Length, 1, "aviso nao bloqueia mais: a remessa fecha")
    ConferirIgual(probe_xmls.Length, 1, "e o XML gera")
    ConferirIgual(resultado["categoria"], Configuracao.CategoriaOkComAvisos
        , "com exige acao a categoria nao e ok")

    ; ─── Só aviso não bloqueia ───────────────────────────────────────────────
    ; "Ja inclusa" e aviso, nao exige acao e nao bloqueia o fechamento.
    PrepararColeta(Map("99887766", [Linha("99887766", "95667788", "7788")]))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Ambulatório",
        "remessa", "",
        "competencia", "",
        "data_entrega", "01/02/2026",
        "data_vencimento", "10/02/2026",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    ; A recusa "ja inclusa" fica no grupo da remessa, como o aviso de convenio.
    itens := ItensAcumulados()
    niveis := []
    for item in itens
        niveis.Push(item["nivel"])
    ConferirIgual(niveis, [Configuracao.NivelItemAviso
        , Configuracao.NivelItemInformativo, Configuracao.NivelItemInformativo
        , Configuracao.NivelItemInformativo]
        , "recusa de aviso nao bloqueia mais: convênio (aviso), resumo, fechada, XML")
    ConferirIgual(probe_fechamentos.Length, 1, "a remessa fecha")
    ConferirIgual(probe_xmls.Length, 1, "e o XML gera")
    ConferirIgual(probe_insercoes[1]["suprimir_impressao"], true
        , "recusa que e so aviso nao impede a supressao da impressao duplicada")

    ; ─── Data sem pendencia: fecha e gera xml ────────────────────────────────
    PrepararColeta(Map("99887766", [Linha("99887766", "55667788", "7788")]))
    probe_eventos_impressao_insercao := [
        Map("tipo", "impressao_andamento_ausente", "timeoutSegundos", 12)
    ]
    probe_eventos_impressao_fechamento := [
        Map("tipo", "impressao_andamento_ausente", "timeoutSegundos", 15)
    ]

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Internamento",
        "remessa", "",
        "competencia", "",
        "data_entrega", "01/02/2026",
        "data_vencimento", "10/02/2026",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    ConferirIgual(probe_fechamentos.Length, 1, "remessa limpa fecha")
    ConferirIgual(probe_insercoes[1]["suprimir_impressao"], true
        , "com datas e sem recusa que exige acao, a impressao do FFCV sera suprimida")
    ConferirIgual(probe_fechamentos[1]["entrega"], "01/02/2026", "a entrega chega ao fechamento")
    ConferirIgual(probe_fechamentos[1]["vencimento"], "10/02/2026", "o vencimento chega ao fechamento")
    ConferirIgual(probe_xmls, ["551"], "o xml sai depois do fechamento, para a remessa fechada")
    itensImpressao := itensComRotulo("551 | 99887766")
    impressaoInsercaoNoGrupo := false
    impressaoFechamentoNoGrupo := false
    for item in itensImpressao {
        if InStr(item["mensagem"], "12")
            impressaoInsercaoNoGrupo := true
        if InStr(item["mensagem"], "15")
            impressaoFechamentoNoGrupo := true
    }
    ConferirIgual(impressaoInsercaoNoGrupo && impressaoFechamentoNoGrupo, true
        , "avisos das duas impressoes mantem o rotulo da remessa")

    ; ─── Uma por protocolo: criação, fechamento e XML em fases ──────────────
    ; Primeiro monta as duas remessas, depois fecha ambas e so entao gera os XMLs.
    PrepararColeta(Map(
        "99887766", [Linha("99887766", "55667788", "7788")],
        "44556677", [Linha("44556677", "55667800", "7788")]
    ))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766,44556677",
        "tipo", "Ambulatório",
        "remessa", "",
        "competencia", "",
        "data_entrega", "01/02/2026",
        "data_vencimento", "10/02/2026",
        "imprimir", "true",
        "uma_por_protocolo", "true",
        "uma_por_conta", "false"
    ))

    ConferirIgual(probe_ordem, [
        "baixa:99887766", "baixa:44556677",
        "montar:551", "montar:552",
        "fechar:551", "fechar:552",
        "xml:551", "xml:552"
    ], "baixa, criacao de todas, fechamento de todas e XMLs por fases")

    ; Uma recusa que exige acao poupa apenas a remessa do protocolo recusado.
    PrepararColeta(Map(
        "99887766", [Linha("99887766", "85667788", "7788")],
        "44556677", [Linha("44556677", "55667800", "7788")]
    ))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766,44556677",
        "tipo", "Ambulatório",
        "remessa", "",
        "competencia", "",
        "data_entrega", "01/02/2026",
        "data_vencimento", "10/02/2026",
        "imprimir", "true",
        "uma_por_protocolo", "true",
        "uma_por_conta", "false"
    ))

    ConferirIgual(probe_ordem, [
        "baixa:99887766", "baixa:44556677",
        "montar:551", "montar:552",
        "fechar:552", "xml:552"
    ], "as duas remessas sao criadas; a recusada nao fecha nem gera XML")

    ; ─── Um protocolo = uma remessa ─────────────────────────────────────────
    ; Com o checkbox a tela cria remessa nova e sem competencia, mesmo com o
    ; formulario preenchido; e sao duas chamadas, uma por protocolo.
    PrepararColeta(Map(
        "99887766", [Linha("99887766", "55667788", "7788")],
        "44556677", [Linha("44556677", "55667800", "7788")]
    ))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766,44556677",
        "tipo", "Ambulatório",
        "remessa", "518974",
        "competencia", "10/2026",
        "data_entrega", "",
        "data_vencimento", "",
        "imprimir", "true",
        "uma_por_protocolo", "true",
        "uma_por_conta", "false"
    ))

    ConferirIgual(probe_insercoes.Length, 2, "uma remessa por protocolo sao duas chamadas")
    ConferirIgual(probe_insercoes[1]["remessa"], "", "remessa nova ignora a remessa informada")
    ConferirIgual(probe_insercoes[1]["competencia"], "", "sem competencia no modo um por um")
    ConferirIgual(probe_insercoes[1]["suprimir_impressao"], false
        , "sem datas, o checkbox de impressao continua valendo")
    ConferirIgual(itensComRotulo("551 | 99887766").Length, 1, "uma remessa por protocolo: so o resumo, a conta inserida foi para o arquivo")
    ConferirIgual(itensComRotulo("552 | 44556677").Length, 1, "a segunda tambem")

    ; ─── Uma conta = uma remessa ────────────────────────────────────────────
    ; Cada conta vira uma chamada, no convenio dela, sempre com remessa nova e sem
    ; competencia. A conta repetida na grade e a devolvida nao viram chamada, e o
    ; aviso da devolvida aparece uma vez, no primeiro grupo do protocolo.
    PrepararColeta(Map(
        "99887766", [
            Linha("99887766", "55667788", "7788"),
            Linha("99887766", "55667788", "7788"),
            Linha("99887766", "55667789", "9900"),
            Linha("99887766", "95667788", "7788", 1)
        ],
        "44556677", [Linha("44556677", "55667800", "7788")]
    ))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766,44556677",
        "tipo", "Ambulatório",
        "remessa", "518974",
        "competencia", "10/2026",
        "data_entrega", "",
        "data_vencimento", "",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "true"
    ))

    ConferirIgual(probe_insercoes.Length, 3, "uma chamada por conta")
    ConferirIgual([probe_insercoes[1]["convenio"], probe_insercoes[2]["convenio"]
        , probe_insercoes[3]["convenio"]], ["7788", "9900", "7788"]
        , "cada conta vai no convenio dela")
    ConferirIgual([probe_insercoes[1]["contas"], probe_insercoes[2]["contas"]
        , probe_insercoes[3]["contas"]], [["55667788"], ["55667789"], ["55667800"]]
        , "uma conta por remessa, sem repeticao")
    ConferirIgual(probe_insercoes[1]["remessa"] . probe_insercoes[2]["remessa"], ""
        , "remessa nova ignora a remessa informada")
    ConferirIgual(probe_insercoes[1]["competencia"] . probe_insercoes[3]["competencia"], ""
        , "sem competencia no modo uma conta")
    ConferirIgual(probe_ordem, [
        "baixa:99887766", "baixa:44556677", "montar:551", "montar:552", "montar:553"
    ], "baixa de todos os protocolos e depois uma remessa por conta")
    itensPrimeiro := itensComRotulo("551 | 99887766")
    ConferirIgual(itensPrimeiro.Length, 2, "o primeiro grupo leva o aviso da devolvida e o resumo")
    ConferirIgual(itensPrimeiro[1]["mensagem"]
        , "Conta 95667788 devolvida; não segue para remessa."
        , "a devolvida avisa uma vez")
    ConferirIgual(itensComRotulo("552 | 99887766").Length, 1
        , "o segundo grupo do protocolo so tem o resumo")

    ; Com os dois checkboxes marcados a conta prevalece, e as datas fecham e geram
    ; o XML de cada remessa em fases.
    PrepararColeta(Map(
        "99887766", [
            Linha("99887766", "55667788", "7788"),
            Linha("99887766", "55667789", "7788")
        ]
    ))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Ambulatório",
        "remessa", "",
        "competencia", "",
        "data_entrega", "01/02/2026",
        "data_vencimento", "10/02/2026",
        "imprimir", "true",
        "uma_por_protocolo", "true",
        "uma_por_conta", "true"
    ))

    ConferirIgual(probe_ordem, [
        "baixa:99887766", "montar:551", "montar:552",
        "fechar:551", "fechar:552", "xml:551", "xml:552"
    ], "uma conta prevalece sobre um protocolo e fecha e gera XML por remessa")

    ; ─── Tudo junto ─────────────────────────────────────────────────────────
    ; Sem o checkbox uma unica chamada leva as contas de todos os protocolos, na
    ; ordem digitada, na remessa informada e com a competencia informada.
    PrepararColeta(Map(
        "99887766", [Linha("99887766", "55667788", "7788")],
        "44556677", [Linha("44556677", "55667800", "7788")]
    ))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766,44556677",
        "tipo", "Ambulatório",
        "remessa", "518974",
        "competencia", "10/2026",
        "data_entrega", "",
        "data_vencimento", "",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    ConferirIgual(probe_insercoes.Length, 1, "tudo junto e uma chamada so")
    ConferirIgual(probe_insercoes[1]["contas"], ["55667788", "55667800"]
        , "tudo junto leva as contas de todos na ordem")
    ConferirIgual(probe_insercoes[1]["remessa"], "518974", "usa a remessa informada")
    ConferirIgual(probe_insercoes[1]["competencia"], "10/2026", "usa a competencia informada")
    ConferirIgual(itensComRotulo("551 | 99887766, 44556677").Length, 1
        , "tudo junto: so o resumo, as contas inseridas foram para o arquivo")

    ; A recusa pertence ao protocolo que trouxe a conta, nao ao grupo inteiro
    ; que formou a remessa.
    PrepararColeta(Map(
        "99887766", [Linha("99887766", "85667788", "7788")],
        "44556677", [Linha("44556677", "55667800", "7788")]
    ))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766,44556677",
        "tipo", "Ambulatório",
        "remessa", "518974",
        "competencia", "10/2026",
        "data_entrega", "01/02/2026",
        "data_vencimento", "10/02/2026",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    ; A conta recusada mantém o protocolo de origem, mas fica sob o grupo da
    ; remessa correspondente.
    itensContaRecusada := itensComRotulo("551 | 99887766")
    ConferirIgual(itensContaRecusada.Length, 1
        , "a recusa fica sob o rotulo da remessa")
    ConferirIgual(itensContaRecusada[1]["nivel"], Configuracao.NivelItemExigeAcao
        , "a recusa exige acao")
    ConferirIgual(InStr(itensContaRecusada[1]["mensagem"], "85667788") > 0, true
        , "a recusa continua identificando a conta")
    ConferirIgual(itensComRotulo("551 | 44556677").Length, 0
        , "o outro protocolo nao recebe o rotulo da conta recusada")
    ConferirIgual(itensComRotulo("551 | 99887766, 44556677").Length, 2
        , "resumo e remessa poupada continuam no rotulo geral do grupo")
    ConferirIgual(probe_fechamentos.Length, 0
        , "a recusa continua bloqueando o fechamento apesar do rotulo individual")
    ConferirIgual(probe_insercoes[1]["suprimir_impressao"], false
        , "com recusa que exige acao, a impressao do FFCV e preservada")
    ConferirIgual(probe_xmls.Length, 0
        , "a recusa continua bloqueando o XML apesar do rotulo individual")

    ; ─── Devolvida avisa e não entra ─────────────────────────────────────────
    ; A devolvida não entra na remessa, mas seu aviso fica no grupo da remessa
    ; que recebeu as outras contas do protocolo.
    PrepararColeta(Map("99887766", [
        Linha("99887766", "55667788", "7788"),
        Linha("99887766", "95667788", "7788", 1),
        Linha("99887766", "95667799", "7788", 1),
        Linha("99887766", "95667799", "7788", 1)
    ]))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Ambulatório",
        "remessa", "",
        "competencia", "",
        "data_entrega", "01/02/2026",
        "data_vencimento", "10/02/2026",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    ConferirIgual(probe_insercoes[1]["contas"], ["55667788"]
        , "a devolvida nao entra na remessa")
    itens := itensComRotulo("551 | 99887766")
    ConferirIgual(itens.Length, 5, "cada devolvida gera uma linha no grupo da remessa")
    ConferirIgual(itens[1]["nivel"], Configuracao.NivelItemAviso, "e aviso")
    ConferirIgual(itens[1]["mensagem"]
        , "Conta 95667788 devolvida; não segue para remessa."
        , "a primeira conta devolvida tem uma linha individual")
    ConferirIgual(itens[2]["nivel"], Configuracao.NivelItemAviso, "a segunda linha tambem e aviso")
    ConferirIgual(itens[2]["mensagem"]
        , "Conta 95667799 devolvida; não segue para remessa."
        , "a conta repetida na grade nao duplica a linha")
    ConferirIgual(probe_fechamentos.Length, 1
        , "o aviso das devolvidas não impede o fechamento de outra remessa")
    ConferirIgual(probe_xmls.Length, 1, "e o XML sai do mesmo jeito")

    ; ─── Protocolo sem conta ────────────────────────────────────────────────
    ; Nada, nem devolvida: avisa por protocolo e não chega a chamar a tela.
    PrepararColeta(Map("99887766", []))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Ambulatório",
        "remessa", "",
        "competencia", "",
        "data_entrega", "",
        "data_vencimento", "",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    ConferirIgual(probe_insercoes.Length, 0, "protocolo vazio nao monta remessa")
    itens := itensComRotulo("— | 99887766")
    ConferirIgual(itens.Length, 1, "o aviso sai com o protocolo no rotulo")
    ; O cenário acima (protocolo sem conta) não cria remessa, então o rótulo
    ; permanece "— | 99887766". O rótulo só muda quando há remessa.
    ConferirIgual(itens[1]["nivel"], Configuracao.NivelItemAviso, "e aviso")
    ConferirIgual(itens[1]["mensagem"], Configuracao.TextoRemessaProtocoloProtocoloSemContas
        , "e o aviso de protocolo vazio, nao o das devolvidas")

    ; ─── Só devolvida: um aviso só ──────────────────────────────────────────
    ; O aviso das devolvidas já diz o que houve; repetir "nenhuma conta a
    ; receber" seria a mesma noticia duas vezes.
    PrepararColeta(Map("99887766", [Linha("99887766", "55667788", "7788", 1)]))

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Ambulatório",
        "remessa", "",
        "competencia", "",
        "data_entrega", "",
        "data_vencimento", "",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    ConferirIgual(probe_insercoes.Length, 0, "protocolo so com devolvida nao monta remessa")
    itens := itensComRotulo("— | 99887766")
    ConferirIgual(itens.Length, 1, "so o aviso das devolvidas")
    ConferirIgual(itens[1]["mensagem"]
        , "Conta 55667788 devolvida; não segue para remessa."
        , "e o aviso das devolvidas")

    ; ─── Baixa sem confirmação de salvamento ────────────────────────────────
    ; A baixa avisa que o F10 foi acionado e a confirmação visual não veio. O
    ; aviso vira item por protocolo, com nível aviso, e não impede o
    ; fechamento: o rótulo é do protocolo, não da remessa. Os outros dois
    ; eventos da baixa não viram item — `sem_registros` já tem dono no macro e
    ; `sem_marca_nova` aparece na contagem final da remessa.
    PrepararColeta(Map("99887766", [Linha("99887766", "55667788", "7788")]))
    probe_eventos_baixa := Map("99887766", [
        Map("tipo", "salvamento_nao_confirmado", "protocolo", "99887766", "timeoutSegundos", 12),
        Map("tipo", "sem_marca_nova", "protocolo", "99887766"),
        Map("tipo", "sem_registros", "protocolo", "99887766")
    ])

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Ambulatório",
        "remessa", "",
        "competencia", "",
        "data_entrega", "01/02/2026",
        "data_vencimento", "10/02/2026",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    ; O aviso de salvamento agora usa o rotulo "-- | protocolo", enquanto resumo,
    ; fechamento e XML mantem o rotulo da remessa.
    itensSalvamento := itensComRotulo("— | 99887766")
    salvamento := 0
    for item in itensSalvamento
        if InStr(item["mensagem"], "Confirmação visual não observada")
            salvamento += 1
    ConferirIgual(salvamento, 1, "so o aviso de salvamento vira item de protocolo")
    ConferirIgual(itensSalvamento[1]["nivel"], Configuracao.NivelItemAviso, "e aviso")
    ConferirIgual(itensSalvamento[1]["mensagem"], "Confirmação visual não observada em 12s; o salvamento pode ter ocorrido."
        , "e o aviso de salvamento, com o prazo da configuracao")
    ConferirIgual(itensComRotulo("551 | 99887766").Length, 3
        , "a remessa leva resumo, fechamento e XML; a conta inserida foi para o arquivo")
    ConferirIgual(probe_fechamentos.Length, 1
        , "o aviso do protocolo nao impede o fechamento da remessa")
    ConferirIgual(probe_xmls.Length, 1, "e o XML sai do mesmo jeito")

    ; ─── Competência criada: a remessa pedida não foi usada ─────────────────
    ; Quando a competência não existia, a tela cria a competência e a remessa
    ; nova, e a remessa informada não pode ser usada. O macro avisa em vez de
    ; deixar a diferença passar calada.
    PrepararColeta(Map("99887766", [Linha("99887766", "55667788", "7788")]))
    probe_competencia_criada := true

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Ambulatório",
        "remessa", "518974",
        "competencia", "11/2026",
        "data_entrega", "",
        "data_vencimento", "",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    itens := itensComRotulo("551 | 99887766")
    ConferirIgual(itens.Length, 2, "o aviso da competência nova vem antes do resumo")
    ConferirIgual(itens[1]["nivel"], Configuracao.NivelItemAviso, "e aviso")
    ConferirIgual(itens[1]["mensagem"]
        , "A competência 11/2026 não existia e foi criada. A remessa 518974 não foi usada; a remessa 551 foi criada."
        , "o aviso nomeia a competência, a remessa ignorada e a remessa criada")

    ; Sem remessa informada nada foi ignorado, e o aviso não sai: ele existe para
    ; dizer qual remessa deixou de ser usada.
    PrepararColeta(Map("99887766", [Linha("99887766", "55667788", "7788")]))
    probe_competencia_criada := true

    ExecutarMacroRemessaProtocolo(Map(
        "protocolos", "99887766",
        "tipo", "Ambulatório",
        "remessa", "",
        "competencia", "11/2026",
        "data_entrega", "",
        "data_vencimento", "",
        "imprimir", "true",
        "uma_por_protocolo", "false",
        "uma_por_conta", "false"
    ))

    itens := itensComRotulo("551 | 99887766")
    ConferirIgual(itens.Length, 1, "sem remessa informada não há aviso de remessa ignorada")
    ConferirIgual(itens[1]["nivel"], Configuracao.NivelItemInformativo, "só o resumo da remessa")

    FileAppend("OK: macro_remessa_protocolo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: macro_remessa_protocolo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
