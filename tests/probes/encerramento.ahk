#Requires AutoHotkey v2.0
#SingleInstance Off

#Include ajudantes.ahk
#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\vendor\WebView2.ahk
#Include ..\..\vendor\JSON.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\resultados.ahk
#Include ..\..\lib\base\execucao\parada.ahk

#Include ..\..\lib\infra\validacao_catalogo.ahk
#Include ..\..\lib\infra\catalogo.ahk
#Include ..\..\lib\infra\integridade.ahk
#Include ..\..\lib\infra\janela_ui.ahk
#Include ..\..\lib\infra\encerramento.ahk
#Include ..\..\lib\infra\erros.ahk
#Include ..\..\lib\infra\execucao_macro.ahk
#Include ..\..\lib\infra\mensagens_ui.ahk
#Include ..\..\lib\infra\contrato_ui.ahk
#Include ..\..\lib\infra\aplicacao_ui.ahk
#Include ..\..\lib\infra\recepcao_ui.ahk
#Include ..\..\lib\infra\ponte_ui.ahk
#Include ..\..\lib\infra\partida.ahk
#Include manifestos_duble.ahk

probe_marcador := A_Temp "\Praxis\encerramento-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

if (A_Args.Length && A_Args[1] = "--falha-envio-ui")
    RodarFalhaEnvioPonteUIProbe()
else if (A_Args.Length && SubStr(A_Args[1], 1, 9) = "--onexit-")
    RodarFilhoOnExit(A_Args[1])

probe_pasta := A_Temp "\Praxis\encerramento-probe-" DllCall("GetCurrentProcessId")
probe_core := CoreProbe()
probe_retorno_macro := ""
probe_estado_notificado := []

try {
    ponte_ui["core"] := probe_core
    DefinirNotificadorEstado(NotificarEstadoProbe)

    ; A traducao categoria -> estado final e o contrato que o dono da execucao
    ; consome. Antes o aplicacao_ui passava a categoria direto, e isso so
    ; funcionava porque "erro" e "parado" sao os mesmos literais nos dois
    ; vocabularios. Aqui as quatro categorias sao afirmadas uma a uma, e uma
    ; categoria fora do contrato tem de recusar com o nome dela.
    if (EstadoFinalDaCategoria(Configuracao.CategoriaOk) != Configuracao.EstadoOciosa)
        throw Error("Categoria ok nao virou estado ociosa")
    if (EstadoFinalDaCategoria(Configuracao.CategoriaOkComAvisos) != Configuracao.EstadoOciosa)
        throw Error("Categoria ok_com_avisos nao virou estado ociosa")
    if (EstadoFinalDaCategoria(Configuracao.CategoriaErro) != Configuracao.EstadoErro)
        throw Error("Categoria erro nao virou estado erro")
    if (EstadoFinalDaCategoria(Configuracao.CategoriaParado) != Configuracao.EstadoParado)
        throw Error("Categoria parado nao virou estado parado")
    categoria_recusada := false
    try EstadoFinalDaCategoria("categoria_que_nao_existe")
    catch ValueError as erro
        categoria_recusada := (erro.What = "EstadoFinalDaCategoria"
            && erro.Extra = "categoria_que_nao_existe")
    if !categoria_recusada
        throw Error("Categoria fora do contrato nao foi recusada com o nome dela")

    PrepararExecucaoProbe("probe_ok", probe_pasta "\ok.txt", MacroRetornoProbe)
    AdicionarItem("informativo", "Conta 3", "informativo")
    AdicionarItem("aviso", "Conta 2", "aviso")
    AdicionarItem("exige_acao", "Conta 1", "acao")
    estado_execucao["itens"].Push(Map("nivel", "aviso", "rotulo", 7, "mensagem", "malformado"))
    probe_retorno_macro := Map("categoria", "ok", "resumo", "3 processadas")
    ExecutarMacroAgendado(
        ponte_ui["catalogo"][MacroAtual()]["entrada"],
        Map(),
        ponte_ui["catalogo"][MacroAtual()],
        AtalhoPararMacro,
        NotificarConclusaoMacroUI
    )
    ConferirMensagemFinal("ok", "ociosa", 3)
    ConferirLogResumo(probe_pasta "\ok.txt", "Concluído — 3 processadas", "probe_ok | Concluído")

    PrepararExecucaoProbe("probe_registro_vazio", probe_pasta "\registro-vazio.txt", MacroRetornoProbe, Map())
    AdicionarItem("informativo", "Conta 5", "processada")
    probe_retorno_macro := Map("categoria", "ok_com_avisos", "resumo", "com avisos")
    ExecutarMacroAgendado(
        ponte_ui["catalogo"][MacroAtual()]["entrada"],
        Map(),
        ponte_ui["catalogo"][MacroAtual()],
        AtalhoPararMacro,
        NotificarConclusaoMacroUI
    )
    ConferirMensagemFinal("ok_com_avisos", "ociosa", 1)
    conteudoRegistroVazio := FileRead(probe_pasta "\registro-vazio.txt", "UTF-8")
    if !InStr(conteudoRegistroVazio, "] probe_registro_vazio | Concluído com avisos")
        throw Error("Manifesto sem cabecalho nao usou fallback de id e resultado")

    PrepararExecucaoProbe("probe_retorno_invalido", probe_pasta "\invalido.txt", MacroRetornoProbe)
    probe_retorno_macro := Map("categoria", "ok", "resumo", "incorreto", "extra", true)
    ExecutarMacroAgendado(
        ponte_ui["catalogo"][MacroAtual()]["entrada"],
        Map(),
        ponte_ui["catalogo"][MacroAtual()],
        AtalhoPararMacro,
        NotificarConclusaoMacroUI
    )
    ConferirMensagemFinal("erro", "erro", 0)
    if (probe_core.mensagens[1]["resumo"] != "Retorno do macro invalido")
        throw Error("Retorno invalido nao produziu resumo claro")

    PrepararExecucaoProbe(
        "probe_finalizacao_falhou",
        probe_pasta "\finalizacao-falhou.txt",
        MacroRetornoProbe
    )
    probe_retorno_macro := Map("categoria", "ok", "resumo", "retorno valido")
    ExecutarMacroAgendado(
        ponte_ui["catalogo"][MacroAtual()]["entrada"],
        Map(),
        Map(),
        AtalhoPararMacro,
        NotificarConclusaoMacroUI
    )
    ConferirMensagemFinal("erro", "erro", 0)
    logFalhaFinalizacao := FileRead(probe_pasta "\finalizacao-falhou.txt", "UTF-8")
    if !(InStr(logFalhaFinalizacao, "Origem: ValidarManifestoMacro")
        && InStr(logFalhaFinalizacao, "Arquivo: ")
        && InStr(logFalhaFinalizacao, "linha "))
        throw Error("Detalhe de falha de finalizacao perdeu origem, arquivo ou linha")

    PrepararExecucaoProbe(
        "probe_cabecalho_proprio",
        probe_pasta "\cabecalho-proprio.txt",
        MacroRetornoProbe,
        Map("cabeçalho", "Cabeçalho próprio")
    )
    AdicionarItem("informativo", "Conta 4", "processada")
    probe_retorno_macro := Map("categoria", "ok_com_avisos", "resumo", "com avisos")
    ExecutarMacroAgendado(
        ponte_ui["catalogo"][MacroAtual()]["entrada"],
        Map(),
        ponte_ui["catalogo"][MacroAtual()],
        AtalhoPararMacro,
        NotificarConclusaoMacroUI
    )
    ConferirMensagemFinal("ok_com_avisos", "ociosa", 1)
    conteudoCabecalhoProprio := FileRead(probe_pasta "\cabecalho-proprio.txt", "UTF-8")
    if !InStr(conteudoCabecalhoProprio, "] Cabeçalho próprio")
        throw Error("Manifesto nao forneceu cabecalho proprio ao log")
    if InStr(conteudoCabecalhoProprio, "probe_cabecalho_proprio | Concluído")
        throw Error("Fallback substituiu cabecalho declarado no manifesto")

    PrepararExecucaoProbe("probe_sem_itens", probe_pasta "\sem-itens.txt", MacroRetornoProbe)
    probe_retorno_macro := Map("categoria", "ok", "resumo", "sem itens")
    ExecutarMacroAgendado(
        ponte_ui["catalogo"][MacroAtual()]["entrada"],
        Map(),
        ponte_ui["catalogo"][MacroAtual()],
        AtalhoPararMacro,
        NotificarConclusaoMacroUI
    )
    ConferirMensagemFinal("ok", "ociosa", 0)
    conteudoSemItens := FileRead(probe_pasta "\sem-itens.txt", "UTF-8")
    if InStr(conteudoSemItens, "probe_sem_itens | Concluído")
        throw Error("Log sem itens recebeu cabecalho de resultado")

    PrepararExecucaoProbe("probe_parada", probe_pasta "\parada.txt", MacroParadaProbe)
    ExecutarMacroAgendado(
        ponte_ui["catalogo"][MacroAtual()]["entrada"],
        Map(),
        ponte_ui["catalogo"][MacroAtual()],
        AtalhoPararMacro,
        NotificarConclusaoMacroUI
    )
    ConferirMensagemFinal("parado", "parado", 0)

    PrepararExecucaoProbe("probe_log_indisponivel", "", MacroRetornoProbe)
    registro_execucao["indisponivel"] := true
    AdicionarItem("aviso", "Log", "Arquivo indisponivel")
    probe_retorno_macro := Map("categoria", "ok", "resumo", "execucao concluida")
    ExecutarMacroAgendado(
        ponte_ui["catalogo"][MacroAtual()]["entrada"],
        Map(),
        ponte_ui["catalogo"][MacroAtual()],
        AtalhoPararMacro,
        NotificarConclusaoMacroUI
    )
    ConferirMensagemFinal("ok_com_avisos", "ociosa", 1)

    ; Caminho real que so destrava depois: a ultima tentativa da linha de rotulo
    ; tem de escrever a mesma categoria que a tela recebeu, e o arquivo tem de
    ; conter o rotulo e nao os itens.
    if !DirExist(probe_pasta)
        DirCreate(probe_pasta)
    PrepararExecucaoProbe("probe_log_destravado", probe_pasta "\destravado.txt", MacroRetornoProbe)
    FileSetAttrib("+R", registro_execucao["caminho"])
    registro_execucao["indisponivel"] := true
    AdicionarItem("aviso", "Log em arquivo indisponivel", "arquivo sem permissao de escrita")
    probe_retorno_macro := Map("categoria", "ok", "resumo", "3 contas")
    ExecutarMacroAgendado(
        ponte_ui["catalogo"][MacroAtual()]["entrada"],
        Map(),
        ponte_ui["catalogo"][MacroAtual()],
        AtalhoPararMacro,
        NotificarConclusaoMacroUI
    )
    ConferirMensagemFinal("ok_com_avisos", "ociosa", 1)

    caminhoDestravado := registro_execucao["caminho"]
    if (caminhoDestravado = "")
        throw Error("Falha do log nao preservou o caminho para a ultima tentativa")
    FileSetAttrib("-R", caminhoDestravado)
    ; A ultima tentativa escreve so a linha de resumo; cabecalho e itens sao um
    ; bloco so e ja falharam. O rotulo tem de ser o mesmo que a tela recebeu.
    conteudoDestravado := FileRead(caminhoDestravado, "UTF-8")
    if !InStr(conteudoDestravado, "] Concluído com avisos — 3 contas")
        throw Error("Arquivo nao recebeu a linha de resumo com a categoria da tela: " conteudoDestravado)
    if InStr(conteudoDestravado, "Conclu")
        && !InStr(conteudoDestravado, "] Concluído com avisos — 3 contas")
        throw Error("Arquivo gravou a categoria original em vez da degradada")

    VerificarFalhaRealLogFinalizacaoProbe()

    VerificarOnExitProbe("--onexit-normal", false)
    VerificarOnExitProbe("--onexit-falha-ponte", true)
    VerificarOnExitSemMacroProbe()
    VerificarFalhaEnvioPonteUIProbe()

    FileAppend("OK: encerramento`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(0)

MsgBox("OK: encerramento")
ExitApp(0)

PrepararExecucaoProbe(id, caminhoLog, entrada, registro := "") {
    global ponte_ui, registro_execucao, probe_core, probe_estado_notificado

    if !DirExist(probe_pasta)
        DirCreate(probe_pasta)

    manifesto := Map(
        "id", id,
        "nome", id,
        "categoria", "Probe",
        "descricao", "",
        "parametros", [],
        "entrada", entrada
    )
    if IsObject(registro)
        manifesto["registro"] := registro
    ponte_ui["catalogo"] := MontarCatalogo([manifesto])
    ponte_ui["core"] := probe_core
    ponte_ui["pronta"] := true
    probe_core.mensagens := []
    probe_estado_notificado := []

    registro_execucao["caminho"] := caminhoLog
    registro_execucao["iniciado"] := true
    registro_execucao["indisponivel"] := false
    registro_execucao["notificador"] := ""

    if (caminhoLog != "" && FileExist(caminhoLog))
        FileDelete(caminhoLog)
    if !IniciarExecucao(id)
        throw Error("Probe nao conseguiu iniciar " id)
    probe_core.mensagens := []
    probe_estado_notificado := []
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: encerramento`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

ConferirMensagemFinal(categoria, estado, quantidadeItens) {
    global probe_core, probe_estado_notificado

    mensagens := probe_core.mensagens
    if (mensagens.Length != 1 || mensagens[1]["tipo"] != "fim")
        throw Error("Finalizacao nao enviou exatamente um fim antes do estado")
    if (mensagens[1]["categoria"] != categoria)
        throw Error("Categoria de fim incorreta: " mensagens[1]["categoria"])
    if (mensagens[1]["itens"].Length != quantidadeItens)
        throw Error("Quantidade de itens saneados incorreta")
    if (probe_estado_notificado.Length != 1 || probe_estado_notificado[1] != estado)
        throw Error("Transicao de estado final nao foi notificada exatamente uma vez")
    if (EstadoAtual() != estado)
        throw Error("Dono do estado nao terminou em " estado)
}

ConferirLogResumo(caminho, resumoEsperado, cabecalhoEsperado) {
    texto := FileRead(caminho, "UTF-8")
    cabecalho := InStr(texto, cabecalhoEsperado)
    acao := InStr(texto, "Conta 1 | acao")
    aviso := InStr(texto, "Conta 2 | aviso")
    informativo := InStr(texto, "Conta 3 | informativo")
    if !InStr(texto, resumoEsperado) || !cabecalho
        throw Error("Resumo ou cabecalho do resultado ausente no arquivo")
    if !(cabecalho < acao && acao < aviso && aviso < informativo)
        throw Error("Itens do arquivo nao estao ordenados por severidade")
    if InStr(texto, "malformado")
        throw Error("Item malformado foi gravado como item de resultado")
    if !InStr(texto, "Item de resultado descartado")
        throw Error("Descarte do item malformado nao ficou registrado")
}

VerificarFalhaRealLogFinalizacaoProbe() {
    global ponte_ui, probe_core, probe_estado_notificado, probe_pasta
    global probe_retorno_macro, registro_execucao

    ponte_ui["core"] := probe_core
    DefinirNotificadorEstado(NotificarEstadoProbe)
    PrepararExecucaoProbe("probe_falha_real_log", "", MacroRetornoProbe)
    IniciarRegistroNaPasta(probe_pasta)
    caminhoLog := registro_execucao["caminho"]
    DefinirNotificadorRegistro(LiberarLogAposFalhaProbe)
    probe_retorno_macro := Map("categoria", "ok", "resumo", "falha real")

    try {
        FileSetAttrib("+R", caminhoLog)
        ExecutarMacroAgendado(
            ponte_ui["catalogo"][MacroAtual()]["entrada"],
            Map(),
            ponte_ui["catalogo"][MacroAtual()],
            AtalhoPararMacro,
            NotificarConclusaoMacroUI
        )

        if !registro_execucao["indisponivel"]
            throw Error("Escrita final nao marcou indisponibilidade apos falha real")
        if InStr(FileGetAttrib(caminhoLog), "R")
            throw Error("Callback nao recuperou gravabilidade do log")

        ConferirMensagemFinal("ok_com_avisos", "ociosa", 1)
        texto := FileRead(caminhoLog, "UTF-8")
        if !InStr(texto, "] Concluído com avisos — falha real")
            throw Error("Resumo final nao registrou a categoria degradada")
        if InStr(texto, "] Concluído — falha real")
            throw Error("Resumo final registrou a categoria original")
    } finally {
        FileSetAttrib("-R", caminhoLog)
    }
}

LiberarLogAposFalhaProbe(nivel, mensagem) {
    global registro_execucao
    FileSetAttrib("-R", registro_execucao["caminho"])
}

VerificarOnExitProbe(argumento, falhaPonte) {
    childPid := 0
    codigo := RunWait(
        Chr(34) A_AhkPath Chr(34) " " Chr(34) A_ScriptFullPath Chr(34) " " argumento,
        A_ScriptDir,
        "Hide",
        &childPid
    )
    if (codigo != 37)
        throw Error("OnExit alterou o exit code original: " codigo)

    caminhoLog := A_Temp "\Praxis\encerramento-filho-" childPid ".txt"
    texto := FileRead(caminhoLog, "UTF-8")
    if !InStr(texto, "Execucao interrompida pelo fechamento do Praxis")
        throw Error("OnExit nao registrou motivo de interrupcao")
    if (InStr(texto, "FecharPonteUI:") > 0 != falhaPonte)
        throw Error("Falha simulada da ponte nao foi agregada como esperado")
    if falhaPonte && (!InStr(texto, "CoreWebView2.Stop:") || !InStr(texto, "Controller.Close:"))
        throw Error("Falha em Stop impediu tentativa independente de Controller.Close")
    FileDelete(caminhoLog)
}

VerificarOnExitSemMacroProbe() {
    childPid := 0
    Run(
        Chr(34) A_AhkPath Chr(34) " " Chr(34) A_ScriptFullPath Chr(34) " --onexit-sem-macro",
        A_ScriptDir,
        "Hide",
        &childPid
    )
    if ProcessWaitClose(childPid, 15) {
        ProcessClose(childPid)
        throw Error("OnExit sem macro ativo nao terminou: provavel MsgBox bloqueando")
    }
}

VerificarFalhaEnvioPonteUIProbe() {
    global ponte_ui, registro_execucao, probe_estado_notificado

    caminhoLog := A_Temp "\Praxis\encerramento-falha-envio-probe.txt"
    DirCreate(A_Temp "\Praxis")
    if FileExist(caminhoLog)
        FileDelete(caminhoLog)
    FileAppend("inicio`n", caminhoLog, "UTF-8")
    ponte_ui["controller"] := ""
    registro_execucao["caminho"] := caminhoLog
    registro_execucao["iniciado"] := true
    registro_execucao["indisponivel"] := false
    DefinirNotificadorEstado(NotificarEstadoProbe)
    if !IniciarExecucao("probe_falha_envio_ui")
        throw Error("Probe nao iniciou execucao para falha de envio")
    probe_estado_notificado := []
    DefinirNotificadorEstado("")
    DefinirNotificadorRegistro("")
    MarcarFalhaEnvioPonteUI("Falha ao enviar mensagem para a interface: falha simulada")
    EncerrarPraxis("Exit", 0)

    if (EstadoAtual() != Configuracao.EstadoErro || MacroAtual() != "")
        throw Error("Falha de envio nao encerrou estado como erro")
    if probe_estado_notificado.Length
        throw Error("Encerramento apos falha tentou notificar novamente a UI")
    if !FileExist(caminhoLog)
        throw Error("Falha de envio UI nao preservou linha final no log")
    texto := FileRead(caminhoLog, "UTF-8")
    if !InStr(texto, "Execucao interrompida pelo fechamento do Praxis")
        throw Error("Falha de envio UI nao registrou interrupcao")
    if !InStr(texto, "Falha ao enviar mensagem para a interface: falha simulada")
        throw Error("Falha de envio UI nao incluiu causa no log")
    FileDelete(caminhoLog)
}

RodarFilhoOnExit(argumento) {
    global encerramento_praxis, estado_execucao, registro_execucao, ponte_ui

    pid := DllCall("GetCurrentProcessId")
    DirCreate(A_Temp "\Praxis")
    caminhoLog := A_Temp "\Praxis\encerramento-filho-" pid ".txt"

    if (argumento != "--onexit-sem-macro") {
        IniciarExecucao("encerramento_probe")
        registro_execucao["caminho"] := caminhoLog
        registro_execucao["iniciado"] := true
        registro_execucao["indisponivel"] := false
    }
    if (argumento = "--onexit-falha-ponte" || argumento = "--onexit-sem-macro")
        ponte_ui["controller"] := Map()

    if !RegistrarEncerramentoPraxis()
        throw Error("OnExit nao registrou callback")
    ExitApp(37)
}

RodarFalhaEnvioPonteUIProbe() {
    global ponte_ui, registro_execucao

    DirCreate(A_Temp "\Praxis")
    pid := DllCall("GetCurrentProcessId")
    caminhoLog := A_Temp "\Praxis\encerramento-falha-envio-" pid ".txt"
    core := CoreProbe()
    core.falhar_envio := true
    if FileExist(caminhoLog)
        FileDelete(caminhoLog)
    FileAppend("inicio`n", caminhoLog, "UTF-8")

    ponte_ui["core"] := core
    ponte_ui["controller"] := ""
    registro_execucao["caminho"] := caminhoLog
    registro_execucao["iniciado"] := true
    registro_execucao["indisponivel"] := false
    IniciarExecucao("probe_falha_envio_ui")
    if !RegistrarEncerramentoPraxis()
        throw Error("OnExit nao registrou callback para falha de envio")

    EnviarParaUI(FormarFim(Configuracao.CategoriaOk, "resultado"))
    throw Error("EnviarParaUI retornou apos falha simulada")
}

NotificarEstadoProbe(estado) {
    global probe_estado_notificado
    RegistrarEstadoProbe(estado, probe_estado_notificado)
}

MacroRetornoProbe(parametros) {
    global probe_retorno_macro
    return probe_retorno_macro
}

MacroParadaProbe(parametros) {
    throw ParadaSolicitada("Parada de teste", "MacroParadaProbe")
}

class CoreProbe {
    __New() {
        this.mensagens := []
        this.falhar_envio := false
    }

    PostWebMessageAsString(texto) {
        if this.falhar_envio
            throw Error("falha simulada")
        this.mensagens.Push(JSON.parse(texto))
    }
}
