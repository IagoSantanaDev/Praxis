#Requires AutoHotkey v2.0
#SingleInstance Force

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
#Include ..\..\lib\infra\catalogo.ahk
#Include ..\..\lib\macros\relatorios_ffcv.ahk
#Include ..\..\lib\macros\parametros_manifesto.ahk
#Include ..\..\lib\macros\eventos_impressao.ahk
#Include ..\..\lib\macros\protocolacao_documentos\regras.ahk
#Include ..\..\lib\macros\protocolacao_documentos\macro.ahk
#Include ..\..\lib\macros\protocolacao_documentos\manifesto.ahk

probe_marcador := A_Temp "\Praxis\macro_protocolacao_documentos-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

; Dublês das duas telas: o probe não abre MV, e quem mede aqui é o macro.
probe_relatorio_caminho := ""
probe_relatorio_chamadas := []
probe_envios := []
probe_protocolo := 0
probe_envio_chamada := 0
probe_envio_interrupcao := ""
probe_fecha_tela := "nao_chamado"

GerarRelatorioPersonalizado(quantidadeDowns, rotuloRelatorio, textoGerador, nomeArquivo) {
    global probe_relatorio_caminho, probe_relatorio_chamadas
    probe_relatorio_chamadas.Push(Map(
        "downs", quantidadeDowns,
        "rotulo", rotuloRelatorio,
        "texto", textoGerador,
        "arquivo", nomeArquivo
    ))
    return probe_relatorio_caminho
}

EnviarContasDocumentos(contas, setorAtual, setorEnvio, tipo, imprimir, quantidadeCopias, podeFechar := "") {
    global probe_envios, probe_protocolo, probe_envio_chamada, probe_envio_interrupcao
    global probe_fecha_tela
    probe_envio_chamada += 1
    if (probe_envio_chamada = 2) {
        if (probe_envio_interrupcao = "fatal")
            throw ErroFatal("Falha de envio simulada", "EnviarContasDocumentos")
        if (probe_envio_interrupcao = "parada") {
            if !MarcarParando()
                throw Error("O probe não conseguiu solicitar parada")
            VerificarParada()
        }
    }

    probe_envios.Push(Map(
        "contas", contas,
        "setor_atual", setorAtual,
        "setor_envio", setorEnvio,
        "tipo", tipo,
        "imprimir", imprimir,
        "copias", quantidadeCopias
    ))
    probe_protocolo += 1
    protocolo := "PROT" probe_protocolo
    RegistrarFato("protocolo_salvo", Map("protocolo", protocolo))
    ; A duble devolve o contrato novo sem evento: a composicao do item de
    ; impressao e provada em macro_fechar_e_xml, e aqui ela viria junto com as
    ; contagens de item que este probe mede.
    resultado := Map("resultado", protocolo, "eventos", [])
    ; Quem decide se a tela de Envio fecha e o macro que chamou: o duble anota
    ; a resposta da politica, que e o que o probe confere.
    probe_fecha_tela := (podeFechar = "" || (IsObject(podeFechar) && podeFechar(resultado)))
    return resultado
}

try {
    pastaCsv := A_Temp "\Praxis\protocolacao_probe"
    DirCreate(pastaCsv)

    ; ─── Manifesto ─────────────────────────────────────────────────────────
    manifesto := ManifestoMacroProtocolacaoDocumentos()
    ValidarManifestoMacro(manifesto)
    ValidarParametrosMacro(manifesto, Map(
        "remessas", "518974, 519141",
        "setor_atual", "34",
        "setor_envio", "356",
        "tipo", "Ambulatorial",
        "quantidade_copias", "1",
        "imprimir", "true",
        "uma_remessa_um_protocolo", "false"
    ))
    esperadoUI := CatalogoParaUI(MontarCatalogo([manifesto]))[1]
    if (esperadoUI["id"] != "protocolacao_documentos"
        || esperadoUI["nome"] != "Protocolação de documentos"
        || esperadoUI["categoria"] != "Movimentação"
        || esperadoUI.Has("entrada"))
        throw Error("Manifesto de protocolação divergiu do contrato de UI")

    ; A ordem dos campos no formulário é a ordem da lista do manifesto.
    ordemEsperada := ["remessas", "setor_atual", "setor_envio", "tipo"
        , "quantidade_copias", "imprimir", "uma_remessa_um_protocolo"]
    for indice, idParametro in ordemEsperada
        if (esperadoUI["parametros"][indice]["id"] != idParametro)
            throw Error("Parâmetro " indice " fora da ordem aprovada: "
                esperadoUI["parametros"][indice]["id"])
    if (!esperadoUI["parametros"][2]["mesma_linha"]
        || !esperadoUI["parametros"][3]["mesma_linha"])
        throw Error("Setor atual e setor de envio não chegaram à UI como mesma linha")
    catalogoSerializado := JSON.stringify(esperadoUI)
    catalogoRecarregado := JSON.parse(catalogoSerializado, true)
    if (catalogoRecarregado["parametros"][2]["mesma_linha"] != JSON.true
        || catalogoRecarregado["parametros"][3]["mesma_linha"] != JSON.true)
        throw Error("mesma_linha não foi serializada como booleano JSON")

    definicoes := Map()
    for definicao in manifesto["parametros"]
        definicoes[definicao["id"]] := definicao
    if (definicoes["tipo"]["opcoes"][1] != "Ambulatorial"
        || definicoes["tipo"]["opcoes"][2] != "Hospitalar")
        throw Error("Opções do select de tipo divergiram")
    if (definicoes["quantidade_copias"]["so_quando_marcado"] != "imprimir"
        || definicoes["imprimir"]["padrao"] != 1
        || definicoes["uma_remessa_um_protocolo"]["padrao"] != 0)
        throw Error("Impressão ou padrão de checkbox divergiu")

    ; ─── Mapa por tipo ─────────────────────────────────────────────────────
    ambulatorial := RegraProtocolacaoDocumentos("ambulatorial")
    hospitalar := RegraProtocolacaoDocumentos("hospitalar")
    if (ambulatorial["downs"] != 121
        || ambulatorial["rotulo"] != "RELATÓRIO DE ATENDIMENTOS DAS REMESSAS AMBULATORIAIS"
        || ambulatorial["nome_arquivo"] != "envio_ambulatorial"
        || ambulatorial["coluna_conta"] != "CD_REG_AMB"
        || ambulatorial["coluna_convenio"] != "CD_CONVENIO")
        throw Error("Regra do ambulatorial divergiu dos valores medidos")
    if (hospitalar["downs"] != 177
        || hospitalar["rotulo"] != "CONSULTA REMESSA E MAQUINETA DAS CONTAS DE INTERNAÇÃO"
        || hospitalar["nome_arquivo"] != "envio_hospitalar"
        || hospitalar["coluna_conta"] != "CONTA"
        || hospitalar["coluna_convenio"] != "")
        throw Error("Regra do hospitalar divergiu dos valores medidos")

    ; O relatorio e a mesma peca para os dois macros: ambulatorio e emergencia
    ; leem o ambulatorial, internamento le o hospitalar. RelatorioDoTipoDeConta
    ; e quem decide, e a tela do FFCV continua tratando os tres como tipos
    ; diferentes — o par de conversao e dela.
    if (RelatorioDoTipoDeConta("ambulatorio")["rotulo"] != ambulatorial["rotulo"]
        || RelatorioDoTipoDeConta("emergencia")["rotulo"] != ambulatorial["rotulo"]
        || RelatorioDoTipoDeConta("internamento")["rotulo"] != hospitalar["rotulo"])
        throw Error("Tipo de conta nao caiu no relatorio correspondente")
    EsperarErro(() => RelatorioDoTipoDeConta("Emergencial"), "Tipo de conta sem relatorio")

    if (ChaveTipoProtocolacaoDocumentos("Ambulatorial") != "ambulatorial"
        || ChaveTipoProtocolacaoDocumentos("Hospitalar") != "hospitalar")
        throw Error("O select não virou chave interna em minúsculas")
    EsperarErro(() => ChaveTipoProtocolacaoDocumentos("Internamento"), "Tipo de envio inválido")
    EsperarErro(() => ChaveTipoProtocolacaoDocumentos("A"), "Tipo de envio inválido")

    ; ─── Entrada do operador ───────────────────────────────────────────────
    minimoRemessa := Configuracao.DigitosRemessaMin
    remessaNoMinimo := SubStr("12345678901234567890", 1, minimoRemessa)
    remessaComZero := "0" remessaNoMinimo
    remessas := ListaDeRemessas(
        " " remessaComZero " , " remessaNoMinimo ",  ")
    if (remessas.Length != 2 || remessas[1] != remessaComZero || remessas[2] != remessaNoMinimo)
        throw Error("Lista de remessas perdeu ordem, Trim ou zeros a esquerda")
    if (ListaDeRemessas(" , " remessaNoMinimo ", ,  ").Length != 1)
        throw Error("Lista de remessas não ignorou item vazio")
    remessaCurta := SubStr("12345678901234567890", 1, minimoRemessa - 1)
    if (ListaDeRemessas(remessaNoMinimo).Length != 1)
        throw Error("A lista de remessas recusou o mínimo configurado")
    EsperarValueErrorContexto(
        () => ListaDeRemessas(remessaCurta),
        "Remessa deve conter somente dígitos e no mínimo " minimoRemessa " dígitos (recebido: " DescreverValorRecusado(remessaCurta) ")",
        "ListaDeRemessas",
        remessaCurta,
        true
    )
    EsperarValueErrorContexto(
        () => ListaDeRemessas("5189A4"),
        "Remessa deve conter somente dígitos e no mínimo " minimoRemessa " dígitos (recebido: " DescreverValorRecusado("5189A4") ")",
        "ListaDeRemessas",
        "5189A4",
        true
    )
    EsperarValueErrorContexto(
        () => ListaDeRemessas(remessaNoMinimo ", " remessaNoMinimo),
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
    if (ValidarSetorProtocolacaoDocumentos("Setor atual", " 34 ") != "34")
        throw Error("Setor válido não foi aparado")
    EsperarErro(() => ValidarSetorProtocolacaoDocumentos("Setor atual", "3a"), "Setor atual inválido")

    ; ─── Leitura do csv: a coluna da conta muda com o tipo ─────────────────
    caminhoAmbulatorial := GravarCsvProbe(pastaCsv "\ambulatorial.csv"
        , "CD_REMESSA;CD_CONVENIO;NM_CONVENIO;INICIO;TERMINO;CD_REG_AMB;ATENDIMENTO"
        , [
            "518974;930;BRADESCO;30/09/2026;30/09/2026;13268779;15290880",
            "518974;930;BRADESCO;30/09/2026;30/09/2026;13268779;15290880",
            "518974;930;BRADESCO;30/09/2026;30/09/2026;13268770;15290880",
            "518974;930;BRADESCO;30/09/2026;30/09/2026;13268771-2;15290880",
            "519141;930;BRADESCO;30/09/2026;30/09/2026;13268890;15290900",
            "",
            "519141;930;BRADESCO;30/09/2026;30/09/2026;;15290900"
        ])
    caminhoHospitalar := GravarCsvProbe(pastaCsv "\hospitalar.csv"
        , "CD_REMESSA;ORIGEM;DS_ORI_ATE;PACIENTE;ATENDIMENTO;TIPO;TP_TISS;CONTA;CD_OPERADORA_EXE"
        , [
            "519141;12;EMERGENCIA;NOME;15296287;I;;936819;447811",
            "518974;12;EMERGENCIA;NOME;15296300;A;;936820;447811"
        ])

    contasAmbulatorial := LerContasPorRemessa(caminhoAmbulatorial, "CD_REG_AMB")
    if (contasAmbulatorial["518974"].Length != 3)
        throw Error("Dedupe de contas do ambulatorial falhou: "
            contasAmbulatorial["518974"].Length)
    ; "13268771-2" vira 132687712: o relatório traz o hífen e a regra é tirar
    ; o que não for dígito, não recusar a linha.
    if (contasAmbulatorial["518974"][2] != "13268770"
        || contasAmbulatorial["518974"][3] != "132687712")
        throw Error("Contas do ambulatorial perderam ordem ou limpeza")
    if (contasAmbulatorial["519141"].Length != 1 || contasAmbulatorial["519141"][1] != "13268890")
        throw Error("Conta vazia não foi ignorada")

    contasHospitalar := LerContasPorRemessa(caminhoHospitalar, "CONTA")
    if (contasHospitalar["519141"][1] != "936819"
        || contasHospitalar["518974"][1] != "936820")
        throw Error("Coluna CONTA do hospitalar não foi lida")

    ; A coluna vem do tipo: ler o csv ambulatorial pedindo CONTA, ou o hospitalar
    ; pedindo CD_REG_AMB, tem que recusar.
    EsperarErro(() => LerContasPorRemessa(caminhoAmbulatorial, "CONTA")
        , "não tem a coluna CONTA")
    EsperarErro(() => LerContasPorRemessa(caminhoHospitalar, "CD_REG_AMB")
        , "não tem a coluna CD_REG_AMB")
    EsperarErro(() => LerContasPorRemessa(pastaCsv "\inexistente.csv", "CONTA")
        , "Arquivo de contas não encontrado")

    ; ─── Agrupamento na ordem digitada ─────────────────────────────────────
    agrupamento := AgruparContasPorRemessa(contasAmbulatorial, ["519141", "518974"])
    if (agrupamento["grupos"].Length != 2
        || agrupamento["grupos"][1]["remessa"] != "519141"
        || agrupamento["grupos"][2]["remessa"] != "518974")
        throw Error("Ordem dos grupos deixou de seguir a lista digitada")
    if (agrupamento["grupos"][1]["contas"][1] != "13268890")
        throw Error("Contas do primeiro grupo não são as da remessa digitada")

    ; ─── Execução completa com as telas dublê ──────────────────────────────
    probe_relatorio_caminho := caminhoAmbulatorial
    if !IniciarExecucao("macro_protocolacao_probe")
        throw Error("Não iniciou execução para o macro")
    ZerarDiario()

    ; Uma chamada só e um protocolo: as duas remessas informadas viram um envio.
    resultado := ExecutarMacroProtocolacaoDocumentos(Map(
        "remessas", "519141, 518974",
        "setor_atual", "34",
        "setor_envio", "356",
        "tipo", "Ambulatorial",
        "quantidade_copias", "1",
        "imprimir", "true",
        "uma_remessa_um_protocolo", "false"
    ))
    if (probe_relatorio_chamadas.Length != 1
        || probe_relatorio_chamadas[1]["downs"] != 121
        || probe_relatorio_chamadas[1]["texto"] != "519141, 518974"
        || probe_relatorio_chamadas[1]["arquivo"] != "envio_ambulatorial")
        throw Error("O relatório não recebeu a regra ou a lista CSV do ambulatorial")
    if (probe_envios.Length != 1 || probe_envios[1]["contas"].Length != 4)
        throw Error("Sem o checkbox, era uma chamada com todas as contas: "
            probe_envios.Length " chamada(s)")
    if (probe_envios[1]["tipo"] != "ambulatorial"
        || probe_envios[1]["setor_atual"] != "34"
        || probe_envios[1]["setor_envio"] != "356"
        || probe_envios[1]["imprimir"] != true
        || probe_envios[1]["copias"] != "1")
        throw Error("A chamada do envio não recebeu os parâmetros do macro")
    ; Sem "uma remessa = um protocolo" a tela de Envio fica aberta para
    ; conferencia.
    if (probe_fecha_tela !== false)
        throw Error("Sem o checkbox a tela de Envio deveria ficar aberta")
    if (resultado["resumo"] != "Envio concluído: 1 protocolo gerado com 4 conta(s).")
        throw Error("Resumo singular divergiu: " resultado["resumo"])
    itens := ItensAcumulados()
    if (itens.Length != 1
        || itens[1]["rotulo"] != "PROT1 | 519141, 518974"
        || itens[1]["mensagem"] != "Protocolo gerado com 4 conta(s).")
        throw Error("Registro do protocolo não trouxe protocolo, remessas e quantidade")
    fatos := FatosDoDiario()
    if (fatos.Length != 1
        || fatos[1]["protocolo"] != "PROT1"
        || fatos[1]["remessa"] != "519141, 518974")
        throw Error("Protocolo salvo perdeu as remessas associadas no contexto")

    EncerrarExecucao(Configuracao.EstadoOciosa)

    ; Os três eventos da tela de Envio viram linha de arquivo (detalhe), e não
    ; item: o operador não precisa vê-los na tela, mas o arquivo guarda o
    ; rastreio. O evento de outra tela passa direto sem virar nada.
    probe_raiz_eventos := A_Temp "\Praxis\macro-protocolacao-eventos-" A_ScriptHwnd
    if !IniciarExecucao("macro_protocolacao_eventos_probe")
        throw Error("Não iniciou execução para os eventos de envio")
    IniciarRegistroNaPasta(probe_raiz_eventos)
    AdicionarItensDeEnvio([
        Map("tipo", "conta_aviso_repetido", "conta", "13273872"),
        Map("tipo", "documento_pendente_baixado", "conta", "13273872", "protocolo", "3342211"),
        Map("tipo", "setor_divergente_corrigido", "conta", "13273872", "protocolo", "PROT9"),
        Map("tipo", "impressao_andamento_ausente", "relatorio", "Relatório de Registro de Envio", "timeoutSegundos", 12)
    ])
    itens := ItensAcumulados()
    if (itens.Length != 0)
        throw Error("Os eventos do envio não deveriam virar item de resultado")
    ; A prova de que não sumiram e o arquivo: as três linhas de detalhe precisam
    ; estar lá, uma por conta, com o texto da configuração.
    conteudo := FileRead(CaminhoLogAtual())
    for texto in [Configuracao.TextoEnvioContaAvisoRepetido
        , Configuracao.TextoEnvioDocumentoPendenteBaixado
        , Configuracao.TextoEnvioSetorDivergenteCorrigido] {
        if !InStr(conteudo, texto)
            throw Error("Evento do envio nao foi para o arquivo: " texto)
    }
    EncerrarExecucao(Configuracao.EstadoOciosa)

    ; Uma chamada por remessa, na ordem digitada, e um protocolo por remessa.
    if !IniciarExecucao("macro_protocolacao_probe")
        throw Error("Não iniciou segunda execução para o macro")
    probe_envios := []
    probe_relatorio_chamadas := []
    resultado := ExecutarMacroProtocolacaoDocumentos(Map(
        "remessas", "519141, 518974",
        "setor_atual", "34",
        "setor_envio", "356",
        "tipo", "Ambulatorial",
        "imprimir", "false",
        "uma_remessa_um_protocolo", "true"
    ))
    if (probe_envios.Length != 2
        || probe_envios[1]["contas"].Length != 1
        || probe_envios[2]["contas"].Length != 3)
        throw Error("Uma remessa = um protocolo não virou uma chamada por remessa")
    if (probe_envios[1]["imprimir"] != false || probe_envios[1]["copias"] != "")
        throw Error("Checkbox desmarcado não zerou a impressão nem as cópias")
    ; Com "uma remessa = um protocolo" a tela de Envio fecha.
    if (probe_fecha_tela !== true)
        throw Error("Com o checkbox a tela de Envio deveria fechar")
    if (resultado["resumo"] != "Envio concluído: 2 protocolos gerados com 4 conta(s).")
        throw Error("Resumo plural divergiu: " resultado["resumo"])
    itens := ItensAcumulados()
    if (itens.Length != 2
        || itens[1]["rotulo"] != "PROT2 | 519141"
        || itens[2]["rotulo"] != "PROT3 | 518974"
        || itens[1]["mensagem"] != "Protocolo gerado com 1 conta(s)."
        || itens[2]["mensagem"] != "Protocolo gerado com 3 conta(s).")
        throw Error("Registro por remessa não associou cada protocolo à remessa correta")
    EncerrarExecucao(Configuracao.EstadoOciosa)

    ; A conclusão de uma remessa deve sobreviver a falha/parada na seguinte.
    for tipoInterrupcao in ["fatal", "parada"] {
        if !IniciarExecucao("macro_protocolacao_probe")
            throw Error("Não iniciou execução para testar interrupção parcial")
        ZerarDiario()
        probe_envios := []
        probe_protocolo := 0
        probe_envio_chamada := 0
        probe_envio_interrupcao := tipoInterrupcao
        interrompido := false
        try ExecutarMacroProtocolacaoDocumentos(Map(
            "remessas", "519141, 518974",
            "setor_atual", "34",
            "setor_envio", "356",
            "tipo", "Ambulatorial",
            "imprimir", "false",
            "uma_remessa_um_protocolo", "true"
        ))
        catch ErroFatal as erro {
            if (tipoInterrupcao != "fatal" || erro.Message != "Falha de envio simulada")
                throw
            interrompido := true
        } catch ParadaSolicitada {
            if (tipoInterrupcao != "parada")
                throw
            interrompido := true
        }

        if !interrompido
            throw Error("A interrupção simulada não encerrou o macro: " tipoInterrupcao)
        if (probe_envios.Length != 1)
            throw Error("O probe não completou exatamente um envio antes da interrupção")
        itens := ItensAcumulados()
        protocoloSalvo := false
        for item in itens {
            if (item["rotulo"] = "PROT1 | 519141"
                && item["mensagem"] = "Protocolo salvo.")
                protocoloSalvo := true
        }
        if (itens.Length != 2
            || itens[1]["rotulo"] != "PROT1 | 519141"
            || itens[1]["mensagem"] != "Protocolo gerado com 1 conta(s)."
            || !protocoloSalvo)
            throw Error("O fim perdeu remessa do protocolo salvo antes da interrupção: " tipoInterrupcao)

        EncerrarExecucao(
            tipoInterrupcao = "fatal" ? Configuracao.EstadoErro : Configuracao.EstadoParado
        )
    }
    probe_envio_interrupcao := ""

    ; ─── Remessa fora da lista vira aviso e eleva a categoria ───────────────
    if !IniciarExecucao("macro_protocolacao_probe")
        throw Error("Não iniciou terceira execução para o macro")
    probe_envios := []
    resultado := ExecutarMacroProtocolacaoDocumentos(Map(
        "remessas", "518974",
        "setor_atual", "34",
        "setor_envio", "356",
        "tipo", "Ambulatorial",
        "imprimir", "false",
        "uma_remessa_um_protocolo", "false"
    ))
    itens := ItensAcumulados()
    if (resultado["categoria"] != Configuracao.CategoriaOkComAvisos)
        throw Error("Remessa fora da lista não elevou a categoria")
    if (ItensDeAviso(itens).Length != 1
        || ItensDeAviso(itens)[1]["mensagem"]
            != "1 conta(s) não entraram no envio porque a remessa não foi informada.")
        throw Error("Aviso de remessa fora da lista divergiu")
    if (probe_envios.Length != 1 || probe_envios[1]["contas"].Length != 3)
        throw Error("Conta da remessa fora da lista entrou no envio")

    ; Remessa digitada sem conta no relatório também avisa e não envia nada.
    EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("macro_protocolacao_probe")
        throw Error("Não iniciou quarta execução para o macro")
    probe_envios := []
    resultado := ExecutarMacroProtocolacaoDocumentos(Map(
        "remessas", "999999",
        "setor_atual", "34",
        "setor_envio", "356",
        "tipo", "Ambulatorial",
        "imprimir", "false",
        "uma_remessa_um_protocolo", "false"
    ))
    if (resultado["resumo"] != Configuracao.TextoEnvioResumoSemEnvio
        || resultado["categoria"] != Configuracao.CategoriaOkComAvisos
        || probe_envios.Length != 0)
        throw Error("Remessa sem contas não virou aviso sem envio")
    EncerrarExecucao(Configuracao.EstadoOciosa)

    ; ─── Macro recusa antes de tocar no MV ─────────────────────────────────
    relatoriosAntes := probe_relatorio_chamadas.Length
    enviosAntes := probe_envios.Length
    EsperarErro(() => ExecutarMacroProtocolacaoDocumentos(Map(
        "remessas", "5189A4", "setor_atual", "34", "setor_envio", "356"
        , "tipo", "Ambulatorial", "imprimir", "false", "uma_remessa_um_protocolo", "false"))
        , "Remessa deve conter somente dígitos")
    EsperarErro(() => ExecutarMacroProtocolacaoDocumentos(Map(
        "remessas", "518974", "setor_atual", "3a", "setor_envio", "356"
        , "tipo", "Ambulatorial", "imprimir", "false", "uma_remessa_um_protocolo", "false"))
        , "Setor atual inválido")
    EsperarErro(() => ExecutarMacroProtocolacaoDocumentos(Map(
        "remessas", "518974", "setor_atual", "34", "setor_envio", "356"
        , "tipo", "Internamento", "imprimir", "false", "uma_remessa_um_protocolo", "false"))
        , "Tipo de envio inválido")
    EsperarErro(() => ExecutarMacroProtocolacaoDocumentos(Map("remessas", "518974"))
        , "Parâmetro setor_atual ausente")
    if (probe_relatorio_chamadas.Length != relatoriosAntes || probe_envios.Length != enviosAntes)
        throw Error("Recusa do macro aconteceu depois de tocar nas telas")

    ; ─── Hospitalar gera o relatório dele ───────────────────────────────────
    probe_relatorio_caminho := caminhoHospitalar
    if !IniciarExecucao("macro_protocolacao_probe")
        throw Error("Não iniciou quinta execução para o macro")
    probe_envios := []
    probe_relatorio_chamadas := []
    ExecutarMacroProtocolacaoDocumentos(Map(
        "remessas", "518974",
        "setor_atual", "34",
        "setor_envio", "356",
        "tipo", "Hospitalar",
        "imprimir", "false",
        "uma_remessa_um_protocolo", "false"
    ))
    if (probe_relatorio_chamadas[1]["downs"] != 177
        || probe_relatorio_chamadas[1]["rotulo"]
            != "CONSULTA REMESSA E MAQUINETA DAS CONTAS DE INTERNAÇÃO"
        || probe_relatorio_chamadas[1]["arquivo"] != "envio_hospitalar")
        throw Error("O relatório hospitalar não saiu com a regra do tipo")
    if (probe_envios[1]["contas"][1] != "936820")
        throw Error("Conta do hospitalar não veio da coluna CONTA")
    EncerrarExecucao(Configuracao.EstadoOciosa)

    ; A relacao do formulario e a garantia de que "uma remessa = um protocolo"
    ; leva o Imprimir junto. Ela so vale se a chave sair do manifesto e chegar
    ; a tela, entao a prova e sobre a projecao, e nao sobre o macro.
    parametroTela := CatalogoParaUI(MontarCatalogo([ManifestoMacroProtocolacaoDocumentos()]))[1]["parametros"]
    imprimirTela := ""
    for parametro in parametroTela {
        if (parametro["id"] = "imprimir")
            imprimirTela := parametro
    }
    if (imprimirTela = "")
        throw Error("O manifesto nao projetou o parametro imprimir para a interface")
    if (!imprimirTela.Has("ligado_quando"))
        throw Error("O imprimir chegou a tela sem ligado_quando: o checkbox de uma remessa por protocolo nao o trava")
    ligado := imprimirTela["ligado_quando"]
    if !(ligado is Array) || ligado.Length != 1 || ligado[1] != "uma_remessa_um_protocolo"
        throw Error("O imprimir nao foi ligado pelo checkbox de uma remessa por protocolo; veio "
            DescreverValorRecusado(ligado))

    FileAppend("OK: macro_protocolacao_documentos`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao(Configuracao.EstadoOciosa)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: macro_protocolacao_documentos")
ExitApp()

GravarCsvProbe(caminho, cabecalho, linhas) {
    ; FileOpen em UTF-8 grava BOM de propósito: é assim que o relatório do MV
    ; chega e o macro precisa sobreviver a ele.
    arquivo := FileOpen(caminho, "w", Configuracao.CodificacaoUtf8)
    arquivo.Write(cabecalho "`n")
    for linha in linhas
        arquivo.Write(linha "`n")
    arquivo.Close()
    return caminho
}

ItensDeAviso(itens) {
    avisos := []
    for item in itens {
        if (item["nivel"] = Configuracao.NivelItemAviso)
            avisos.Push(item)
    }
    return avisos
}

EsperarErro(acao, trecho) {
    capturado := false
    try {
        acao.Call()
    } catch as erro {
        capturado := true
        if !(erro is Error) || !InStr(erro.Message, trecho)
            throw Error("Erro sem o trecho esperado (" trecho "): " Type(erro))
    }
    if !capturado
        throw Error("Era esperado erro contendo: " trecho)
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: macro_protocolacao_documentos`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}