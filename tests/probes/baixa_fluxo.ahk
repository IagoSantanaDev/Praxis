#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\popups.ahk
#Include ..\..\lib\telas\baixa_documentos\constantes.ahk
#Include ..\..\lib\telas\baixa_documentos\auxiliares.ahk
#Include ..\..\lib\telas\baixa_documentos\partes.ahk
#Include ..\..\lib\telas\baixa_documentos\fluxo.ahk

probe_marcador := A_Temp "\Praxis\baixa_fluxo-" A_ScriptHwnd ".txt"
probe_raiz_log := A_Temp "\Praxis\baixa-fluxo-log-" A_ScriptHwnd
probe_notificacoes_ui := []
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
; Assets da tela no layout de distribuicao: ClicarEConferir resolve o
; caminho antes do clique, entao imagem ausente e instalacao quebrada.
pastaImagemProbe := A_ScriptDir "\ImageSearch"
DirCreate(pastaImagemProbe)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_consulta.png"
    , pastaImagemProbe "\mv_consulta.png", 1)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_salvo.png"
    , pastaImagemProbe "\mv_salvo.png", 1)

try {
    clipboardAntes := ClipboardAll()
    entradaInvalidaCapturada := false
    try {
        BaixarProtocolo("123456", false)
    } catch ValueError as erro {
        entradaInvalidaCapturada := true
        if (erro.What != "BaixarProtocolo")
            throw Error("Validacao de protocolo nao identificou BaixarProtocolo")
    }
    if !entradaInvalidaCapturada
        throw Error("BaixarProtocolo aceitou protocolo curto")
    assinaturaTexto := DescreverValorRecusado(Map("hwnd", 123, "classe", "Janela", "controles", 4))
    if (Type(assinaturaTexto) != "String" || !InStr(assinaturaTexto, "hwnd=123")
        || !InStr(assinaturaTexto, "classe=Janela") || !InStr(assinaturaTexto, "controles=4"))
        throw Error("Assinatura de tela nao foi convertida em texto para o registro")
    if !IniciarExecucao("baixa_fluxo_probe")
        throw Error("Nao iniciou execucao para testar finalizacao")
    IniciarRegistroNaPasta(probe_raiz_log)

    semRegistros := NovaColeta()
    eventos := []
    FinalizarBaixa("janela sintetica", "1234567", semRegistros, false, eventos)
    if (ItensAcumulados().Length != 0)
        throw Error("Fluxo de tela nao deveria criar item de resultado")
    if (eventos.Length != 1 || eventos[1]["tipo"] != "sem_registros"
        || eventos[1]["protocolo"] != "1234567")
        throw Error("Finalizacao sem registros nao devolveu o evento sem_registros")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("baixa_fluxo_marcadas_probe")
        throw Error("Nao iniciou execucao para testar marcacoes pendentes")
    IniciarRegistroNaPasta(probe_raiz_log)
    coletaMarcadas := NovaColeta()
    coletaMarcadas["marcadas"] := 1
    salvamentoTentado := false
    eventosMarcadas := []
    try {
        FinalizarBaixa("janela sintetica", "1234567", coletaMarcadas, false, eventosMarcadas)
    } catch ErroFatal as erro {
        if (erro.What != "SalvarBaixa")
            throw
        salvamentoTentado := true
    }
    if (!salvamentoTentado || ItensAcumulados().Length != 0)
        throw Error("Finalizacao tratou marcacoes pendentes como ausencia de registros")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("baixa_fluxo_devolvidas_probe")
        throw Error("Nao iniciou execucao para teste de devolvidas")
    IniciarRegistroNaPasta(probe_raiz_log)
    coletaDevolvidas := NovaColeta()
    coletaDevolvidas["devolvidas"] := 2
    eventosDevolvidas := []
    FinalizarBaixa("janela sintetica", "1234567", coletaDevolvidas, false, eventosDevolvidas)
    if (ItensAcumulados().Length != 0)
        throw Error("Fluxo de tela nao deveria criar item de resultado")
    if (eventosDevolvidas.Length != 3
        || eventosDevolvidas[1]["tipo"] != "sem_marca_nova"
        || eventosDevolvidas[2]["tipo"] != "contas_devolvidas"
        || eventosDevolvidas[2]["quantidade"] != 2
        || eventosDevolvidas[3]["tipo"] != "contagens"
        || eventosDevolvidas[3]["marcadas"] != 0
        || eventosDevolvidas[3]["devolvidas"] != 2)
        throw Error("Finalizacao sem contas nao devolveu devolvidas e contagens aproximadas")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("baixa_fluxo_aninhado_probe")
        throw Error("Nao iniciou execucao para testar saida aninhada")
    IniciarRegistroNaPasta(probe_raiz_log)
    DefinirNotificadorRegistro(CapturarNotificacaoUIProbe)
    ; Baixa chamada por dentro de outro fluxo: nao notifica a tela em nenhum
    ; caso, e o arquivo guarda o evento mesmo quando ninguem mostra.
    coletaAninhada := NovaColeta()
    coletaAninhada["devolvidas"] := 2
    eventosAninhados := []
    FinalizarBaixa("janela sintetica", "1234567", coletaAninhada, false, eventosAninhados)
    if (ItensAcumulados().Length != 0 || probe_notificacoes_ui.Length != 0)
        throw Error("Fluxo de tela emitiu item ou aviso para a interface")
    ; O log novo por execução mora em uma subpasta do macro, com carimbo de
    ; tempo no nome; o caminho vem do próprio registro.
    caminhoLogAninhado := CaminhoLogAtual()
    conteudoAninhado := FileRead(caminhoLogAninhado)
    linhaDevolvidas := ""
    for linha in StrSplit(conteudoAninhado, "`n")
        if InStr(linha, "Baixa: evento contas_devolvidas.")
            linhaDevolvidas := linha
    ; A ordem das chaves e a de percurso do Map, entao a assercao olha a linha
    ; e cada dado dentro dela, e nao a linha inteira.
    if (linhaDevolvidas = ""
        || !InStr(linhaDevolvidas, "protocolo=1234567")
        || !InStr(linhaDevolvidas, "quantidade=2"))
        throw Error("Fluxo de tela nao preservou o evento no arquivo de log. Conteudo: " conteudoAninhado)
    DefinirNotificadorRegistro("")
    EncerrarExecucao(Configuracao.EstadoOciosa)

    A_Clipboard := clipboardAntes
    FileAppend("OK: baixa_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    ; A pasta sai primeiro: qualquer coisa que lance depois nao a deixa
    ; dentro do repositorio.
    if DirExist(pastaImagemProbe)
        DirDelete(pastaImagemProbe, true)
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao(Configuracao.EstadoOciosa)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: baixa_fluxo")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: baixa_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

CapturarNotificacaoUIProbe(nivel, mensagem) {
    global probe_notificacoes_ui
    probe_notificacoes_ui.Push(Map("nivel", nivel, "mensagem", mensagem))
}