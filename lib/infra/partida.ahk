; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Partida do Praxis: ordem de partida do Anexo D, protecao unica de erro e a
; CLI --integrity-check. Este arquivo e quem decide modo compilado x source,
; e por isso que a regra "manifesto vazio ou ausente e falha" mora aqui e nao
; em integridade.ahk, que segue pura e testada fora de qualquer pacote.
;
; encerramento.ahk registra OnExit logo depois da integridade, antes de criar
; pasta, catalogo, janela ou qualquer outro recurso que exija limpeza.

global praxis_politica_expoente_publico := "010001"
global praxis_politica_modulo_publico := "C084D17DD74D93C4D342361ECD3D70B66E5FDA26A59F30015DDB9B2763DC0D968B3467BB667C10E562AEA6611BC583473F1A0410580E6B6A93658213004A900F3A00BC89F7C1D7FA46835FC813667F8837E8E37877090FB42116385A222A82D2613D925C0F05CD91FB60CE637863F35CD696BF1D6AE94A61B4B8A65396F26D2B6C0FEDDA3CC7812CB867C1207345B749F43AE85AD9CFEB401E5FA9275C6BE4F18D17F71BCB8DF66D17FED1DE288A77C82CADC786B5573CB3E664BB5FD1C334B3A99243ABB9F0A802E3CD60E277EA71D94BC13D6F111D71639B58F755A5BDF019BC8A22935D5301B5222B588B3C332B22F82867F003FCCB0D13F7B1D00EF27AB1"

; Handle do mutex de instancia unica. Fica vivo enquanto o processo rodar;
; ao encerrar, o Windows libera o mutex automaticamente.
global praxis_mutex_instancia := 0

IniciarPraxis() {
    if A_Args.Length {
        ProcessarArgumentosPartida()
        return
    }

    if !AcessoPraxisPermitido()
        NegarAcessoPraxis()

    ; Instancia unica por mutex nomeado, e nao por titulo de janela: a
    ; checagem por WinExist so acontece depois que a janela existe, e duas
    ; partidas simultaneas passavam antes desse ponto. O mutex e criado
    ; antes de qualquer recurso, fechando a corrida.
    ;
    ; O last-error e zerado antes da chamada porque CreateMutexW bem-sucedido
    ; nao o limpa: medido, uma chamada anterior que deixou ERROR_ALREADY_EXISTS
    ; faz a guarda recusar uma partida limpa, e o operador ve "O Praxis ja esta
    ; em execucao" sem haver instancia nenhuma.
    DllCall("SetLastError", "UInt", 0, "Int")
    praxis_mutex_instancia := DllCall("CreateMutexW", "Ptr", 0, "Int", 1
        , "Str", "PraxisV3SingleInstance", "Ptr")
    if (A_LastError = 183) { ; ERROR_ALREADY_EXISTS
        if praxis_mutex_instancia
            DllCall("CloseHandle", "Ptr", praxis_mutex_instancia)
        praxis_mutex_instancia := 0
        MsgBox("O Praxis já está em execução.", "Praxis", "Icon!")
        ExitApp()
    }

    try {
        ; 1. Integridade: com o Praxis servido pela rede, arquivo alterado e
        ; risco real, e se falhar nada mais roda.
        if A_IsCompiled
            VerificarIntegridadePartida()

        ; OnExit e registrado depois da integridade e antes de criar recursos.
        RegistrarEncerramentoPraxis()

        ; 3. Pastas: so Documentos\Praxis e falha de partida. A pasta Logs e
        ; criada por IniciarRegistro, que ja tem o caminho de aviso próprio.
        CriarPastaTrabalhoPartida()

        ; 4. Catalogo: montado antes da janela porque a UI o pede na partida.
        ; 5. Dono do estado: ja nasce ocioso com o proprio include.
        catalogo := MontarCatalogo([ManifestoMacroBaixaDocumentos()
            , ManifestoMacroProtocolacaoDocumentos()
            , ManifestoMacroRemessaProtocolo()
            , ManifestoMacroUnirRemessas()
            , ManifestoMacroFecharEGerarXml()
            , ManifestoMacroImprimirRelatorioRemessa()])

        ; A base na conhece envelope nem WebView2: quem entrega o
        ; destino da UI e a partida.
        LigarBaseNaPonteUI()

        ; 6 e 7. Janela, WebView2 oculto, handshake e revelacao moram na ponte.
        IniciarPonteUI(ObterHTMLPartida(), catalogo, ResolverWebViewLoaderPartida())
    } catch as erro {
        FalharPartida(DescreverErro(erro, "Falha inesperada na partida"))
    }

    Persistent()
}

; Em source a politica nao se aplica (decisao 2.21). Fora da partida, quem
; chama e aplicacao_ui.ahk, antes de cada macro: o Praxis fica aberto no
; compartilhamento de rede, e uma politica reassinada ou vencida precisa valer
; sem esperar o operador fechar a janela.
AcessoPraxisPermitido() {
    return !A_IsCompiled || VerificarAcessoUsuarioPartida(A_UserName, A_ScriptDir)
}

NegarAcessoPraxis() {
    MsgBox("Acesso negado.", "Praxis", "Iconx")
    ExitApp(Configuracao.CodigoSaidaFalhaPartida)
}

VerificarAcessoUsuarioPartida(usuario, base := A_ScriptDir) {
    global praxis_politica_expoente_publico, praxis_politica_modulo_publico

    try {
        if (Type(usuario) != "String" || usuario = "")
            throw ValueError("Nome de usuário inválido", "VerificarAcessoUsuarioPartida")
        if (Type(base) != "String" || base = "")
            throw ValueError("Diretório da política inválido", "VerificarAcessoUsuarioPartida")

        caminhoManifesto := base "\Praxis-build-manifest.json"
        caminhoAssinatura := base "\Praxis-build-manifest.sig"
        if !FileExist(caminhoManifesto) || !FileExist(caminhoAssinatura) {
            OutputDebug("Praxis: manifesto de build ou assinatura de acesso ausente.")
            return false
        }

        conteudo := FileRead(caminhoManifesto, "RAW")
        assinatura := FileRead(caminhoAssinatura, "RAW")
        if !VerificarAssinaturaRsa2048(conteudo, assinatura,
            praxis_politica_expoente_publico, praxis_politica_modulo_publico) {
            OutputDebug("Praxis: assinatura do manifesto de build inválida.")
            return false
        }

        politica := JSON.parse(StrGet(conteudo, conteudo.Size, Configuracao.CodificacaoUtf8))
        if !(politica is Map) || !politica.Has("accessPolicy")
            throw ValueError("Manifesto sem política de acesso", "VerificarAcessoUsuarioPartida")

        return AutorizarPoliticaAcessoPartida(
            politica,
            usuario,
            FormatTime(, "yyyy-MM-dd")
        )
    } catch as erro {
        OutputDebug("Praxis: política de acesso recusada: " erro.Message)
        return false
    }
}

AutorizarPoliticaAcessoPartida(politica, usuario, dataAtual) {
    if !(politica is Map) || !politica.Has("accessPolicy")
        throw ValueError("Manifesto sem política de acesso", "VerificarAcessoUsuarioPartida")

    configuracaoAcesso := politica["accessPolicy"]
    if !(configuracaoAcesso is Map) || configuracaoAcesso.Count != 2
        throw ValueError("Formato da política de acesso inválido", "VerificarAcessoUsuarioPartida")
    if !configuracaoAcesso.Has("blockedWindowsUsers")
        throw ValueError("Lista de usuários bloqueados ausente", "VerificarAcessoUsuarioPartida")
    if !configuracaoAcesso.Has("validUntil")
        throw ValueError("Data de validade ausente", "VerificarAcessoUsuarioPartida")

    usuariosBloqueados := configuracaoAcesso["blockedWindowsUsers"]
    if !(usuariosBloqueados is Array)
        throw ValueError("Lista de usuários bloqueados inválida", "VerificarAcessoUsuarioPartida")

    validade := configuracaoAcesso["validUntil"]
    if (Type(validade) != "String" || !RegExMatch(validade, "^\d{4}-\d{2}-\d{2}$"))
        throw ValueError("Data de validade inválida", "VerificarAcessoUsuarioPartida")
    if (StrCompare(dataAtual, validade) >= 0) {
        OutputDebug("Praxis: política de acesso vencida.")
        return false
    }

    for usuarioBloqueado in usuariosBloqueados {
        if (Type(usuarioBloqueado) != "String" || usuarioBloqueado = ""
            || Trim(usuarioBloqueado) != usuarioBloqueado)
            throw ValueError("Nome de usuário bloqueado inválido", "VerificarAcessoUsuarioPartida")
        if (usuario = usuarioBloqueado) {
            OutputDebug("Praxis: usuário bloqueado pela política de acesso.")
            return false
        }
    }
    return true
}

; ─── CLI ──────────────────────────────────────────────────────────────────

ProcessarArgumentosPartida() {
    if (A_Args[1] = "--integrity-check") {
        ; Em source a execucao normal pode ignorar a integridade, e o CLI
        ; devolve 2 sem gravar log, porque recusar o modo nao e a mesma
        ; coisa que reprovar a integridade.
        if !A_IsCompiled
            ExitApp(Configuracao.CodigoSaidaArgumentoInvalido)
        VerificarIntegridadePartida(true)
        ExitApp(Configuracao.CodigoSaidaSucesso)
    }

    MsgBox("Argumento desconhecido: " A_Args[1] "`n`nO Praxis aceita apenas --integrity-check, que nao abre a interface.",
        Configuracao.TituloJanela, "Iconx")
    ExitApp(Configuracao.CodigoSaidaArgumentoInvalido)
}

VerificarIntegridadePartida(silencioso := false) {
    global manifesto_integridade_runtime

    ; Em executavel, manifesto ausente ou vazio e build quebrado, nao pacote
    ; integro: sem allowlist nao ha o que conferir e o verificador devolvia
    ; "ok" para um executavel que pode ter sido adulterado.
    if !IsSet(manifesto_integridade_runtime) || !(manifesto_integridade_runtime is Map) {
        FalharIntegridadePartida(
            [Map("caminho", "manifesto de integridade", "motivo", "ausente")], silencioso)
    }
    if manifesto_integridade_runtime.Count = 0
        FalharIntegridadePartida(
            [Map("caminho", "manifesto de integridade", "motivo", "vazio")], silencioso)

    resultado := VerificarIntegridade(manifesto_integridade_runtime, A_ScriptDir)
    if !resultado["ok"]
        FalharIntegridadePartida(resultado["falhas"], silencioso)

    return true
}

FalharIntegridadePartida(falhas, silencioso) {
    linhas := []
    for falha in falhas
        linhas.Push(FormatarFalhaIntegridade(falha))

    caminhoLog := Configuracao.CaminhoLogIntegridade
    gravou := GravarLogIntegridade(caminhoLog, falhas)

    if !silencioso {
        corpo := ""
        for linha in linhas
            corpo .= "`n" linha

        MsgBox("A verificacao de integridade do Praxis falhou. Os arquivos a seguir estao ausentes, alterados ou ilegiveis:" corpo
            "`n`n" (gravou ? "O detalhe tambem foi gravado em " caminhoLog "."
                           : "Nao foi possivel gravar o log em " caminhoLog ".")
            "`n`nBaixe o pacote novamente do servidor e tente de novo.",
            "Praxis - integridade invalida", "Iconx")
    }
    ExitApp(Configuracao.CodigoSaidaFalhaIntegridade)
}

; ─── Ambiente ─────────────────────────────────────────────────────────────

CriarPastaTrabalhoPartida() {
    pasta := Configuracao.PastaTrabalho
    try DirCreate(pasta)
    catch OSError as erro
        throw ErroFatal("Nao foi possivel criar a pasta de trabalho " pasta ": " erro.Message,
            "CriarPastaTrabalhoPartida")

    if !DirExist(pasta)
        throw ErroFatal("A pasta de trabalho " pasta " nao existe depois da criacao",
            "CriarPastaTrabalhoPartida")
}

ObterHTMLPartida() {
    global praxis_ui_base64

    if A_IsCompiled {
        if !IsSet(praxis_ui_base64) || Trim(praxis_ui_base64) = ""
            throw ErroFatal("A interface embutida nao foi encontrada no executavel", "ObterHTMLPartida")
        return DecodificarBase64Utf8(praxis_ui_base64)
    }

    caminho := Configuracao.CaminhoUi
    if !FileExist(caminho)
        throw ErroFatal("Interface nao encontrada em " caminho, "ObterHTMLPartida")
    return FileRead(caminho, Configuracao.CodificacaoUtf8)
}

ResolverWebViewLoaderPartida() {
    ; Regra unica para os dois layouts: no pacote a DLL fica ao lado do .exe e
    ; no source em vendor\. O primeiro que existir ganha; sem ramo por modo.
    candidatos := [
        Configuracao.CaminhoLoaderDistribuicao,
        Configuracao.CaminhoLoaderSource
    ]

    for caminho in candidatos
        if FileExist(caminho)
            return caminho

    testados := ""
    for caminho in candidatos
        testados .= (testados = "" ? "" : "`n") caminho

    throw ErroFatal("WebView2Loader nao encontrado. Procurado em:`n" testados,
        "ResolverWebViewLoaderPartida")
}

; ─── Base ligada na ponte ──────────────────────────────────────────────────

LigarBaseNaPonteUI() {
    DefinirNotificadorEstado(NotificarEstadoNaUI)
    DefinirNotificadorRegistro(NotificarRegistroNaUI)
}

; ─── Falha ────────────────────────────────────────────────────────────────

FalharPartida(mensagem) {
    MsgBox("O Praxis nao pode iniciar.`n`n" mensagem
        "`n`nSe o problema continuar, baixe o pacote novamente do servidor.",
        Configuracao.TituloJanela, "Iconx")
    ExitApp(Configuracao.CodigoSaidaFalhaPartida)
}
