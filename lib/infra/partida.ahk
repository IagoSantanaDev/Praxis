; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Partida do Praxis: ordem de partida do Anexo D, protecao unica de erro e a
; CLI --integrity-check. Este arquivo e quem decide modo compilado x source,
; e por isso que a regra "manifesto vazio ou ausente e falha" mora aqui e nao
; em integridade.ahk, que segue pura e testada fora de qualquer pacote.
;
; encerramento.ahk registra OnExit logo depois da integridade, antes de criar
; pasta, catalogo, janela ou qualquer outro recurso que exija limpeza.

global praxis_politica_expoente_publico := "010001"
global praxis_politica_modulo_publico := "AA7AB03B86579B0C0FC046DC77587459D82967E7192B65B5D705A000F50BA715A22752E7B46C2052DEB9829C55FC1D6658D870A090D9616B25DB11F4693F4D88D7D55DFB6B3DC676488B23770018EA2EE8709BF9C64E3C09349C25E84332CE387B414F889ACC4202400355E414FB22167093768129507D3834520A71A0DBC2972D5803C35B06B885E92F415AB5A4E8EC2954D60E44D428852AA62A6FFEBA9CA57BE18FACABA53C611D63C9BA7FCD58E1A6FCA9623B9A01C4D535D76E76BF5BFF6964C7504C0EFFD3F5C7F70242C63A7F04E2146B1C0E4F2E9D78740F02AD80DDFF8DA2FE15C1CEFA6F8566A6F15F588D33C225E2024A8F7BAF7BAAFB018D33C9"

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
            , ManifestoMacroCancelarEAbrirRemessa()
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
