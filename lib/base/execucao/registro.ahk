; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
registro_execucao := Map(
    "caminho", "",
    "notificador", "",
    "iniciado", false,
    "indisponivel", false,
    "contexto", [],
    "diario", []
)

DefinirNotificadorRegistro(funcao) {
    global registro_execucao
    registro_execucao["notificador"] := funcao
}

; Contexto de log: remessa e protocolo atuais. Empilhado, para que um grupo
; (macro) defina o contexto e um laço de contas possa sobrescrever a coluna do
; protocolo e restaurar ao sair, com try/finally. Valor ausente vira "—".
DefinirContextoRegistro(remessa, protocolos) {
    global registro_execucao

    if (Type(remessa) != "String")
        remessa := String(remessa)
    if (Type(protocolos) != "String")
        protocolos := String(protocolos)
    if (remessa = "")
        remessa := "—"
    if (protocolos = "")
        protocolos := "—"

    registro_execucao["contexto"].Push(Map(
        "remessa", remessa,
        "protocolo", protocolos
    ))
}

LimparContextoRegistro() {
    global registro_execucao
    if (registro_execucao["contexto"].Length > 0)
        registro_execucao["contexto"].Pop()
}

ContextoRegistroAtivo() {
    global registro_execucao
    return registro_execucao["contexto"].Length > 0
}

ContextoRegistroAtual() {
    global registro_execucao
    if (registro_execucao["contexto"].Length = 0)
        return Map("remessa", "—", "protocolo", "—")
    return registro_execucao["contexto"][registro_execucao["contexto"].Length]
}

IniciarRegistro() {
    IniciarRegistroNaPasta(Configuracao.PastaLogs)
}

IniciarRegistroNaPasta(raiz) {
    global registro_execucao, praxis_versao

    if (Type(raiz) != "String" || raiz = "")
        throw ValueError("Pasta de destino do registro deve ser texto nao vazio",
            "IniciarRegistroNaPasta", raiz)

    registro_execucao["caminho"] := ""
    registro_execucao["iniciado"] := false
    registro_execucao["indisponivel"] := false
    registro_execucao["contexto"] := []
    registro_execucao["diario"] := []
    id := MacroAtual()
    if !IdMacroValido(id)
        throw ValueError("Id de macro invalido para nome de arquivo", "IniciarRegistro", id)

    versao := IsSet(praxis_versao) ? praxis_versao : ""
    pastaMacro := raiz "\" id
    carimbo := FormatTime(, "yyyy-MM-dd_HH-mm-ss")

    ; Cada execucao nasce com nome proprio. O arquivo atual nao e renomeado
    ; nem sobrescrito; a poda ocorre depois da abertura bem-sucedida.
    try {
        DirCreate(pastaMacro)
        MigrarLogsLegados(raiz, id, pastaMacro)
    } catch {
        ; A organizacao dos arquivos antigos nao pode impedir o log novo.
    }
    caminho := NovoCaminhoLog(pastaMacro, id, carimbo)

    registro_execucao["caminho"] := caminho
    registro_execucao["iniciado"] := true

    try {
        DirCreate(pastaMacro)
        arquivo := FileOpen(caminho, "w", Configuracao.CodificacaoUtf8)
        try {
            arquivo.WriteLine(versao)
            arquivo.WriteLine(id " — " FormatTime(, "dd/MM/yyyy HH:mm:ss"))
        } finally {
            arquivo.Close()
        }
        PodarLogsMacro(pastaMacro, id, caminho)
    } catch OSError as erro {
        IndisponibilizarRegistro(caminho, erro)
        return
    }
}

; O estado do log e privado deste arquivo. Quem precisa ler chama estas duas,
; e nao `global registro_execucao`: medir em 2.0.30 que `Map["chave"]` com
; chave ausente lanca `UnsetItemError`, entao um renome de chave aqui viraria
; excecao nos dois consumidores, e um deles e o `OnExit` — onde a excecao
; impediria a ultima linha do log de ser gravada. Os outros dois mapas com
; estado do projeto (`estado_execucao` e `encerramento_praxis`) ja eram
; acessados so pelo arquivo que os declara; este era o unico com furo.
; Os probes continuam montando o estado direto, porque montar estado e o que
; o probe faz — `tests/checks/estado_global.py` cobra o padrao em `lib/`.
CaminhoLogAtual() {
    global registro_execucao
    return registro_execucao["caminho"]
}

RegistroIndisponivel() {
    global registro_execucao
    return registro_execucao["indisponivel"]
}

; Porta unica para saber se a proxima linha seria mesmo gravada. O caminho nao
; responde isso: IndisponibilizarRegistro o preserva de proposito, para a ultima
; tentativa do rotulo, entao caminho preenchido nao significa gravacao de pe.
RegistroAtivo() {
    global registro_execucao
    return registro_execucao["iniciado"] && !registro_execucao["indisponivel"]
}

Registrar(nivel, texto, notificarUI := true) {
    global registro_execucao

    if (nivel != Configuracao.NivelRegistroDetalhe
        && nivel != Configuracao.NivelRegistroEtapa
        && nivel != Configuracao.NivelRegistroAviso
        && nivel != Configuracao.NivelRegistroErro)
        throw ValueError("Nivel de registro invalido", "Registrar", nivel)
    if !registro_execucao["iniciado"]
        return false

    if !registro_execucao["indisponivel"] {
        if ContextoRegistroAtivo() {
            ctx := ContextoRegistroAtual()
            linha := PrefixarHorarioLog(ctx["remessa"] " | " ctx["protocolo"] " | " texto)
        } else {
            linha := PrefixarHorarioLog(texto)
        }
        EscreverLinhaRegistro(linha)
    }

    if (notificarUI && (nivel = Configuracao.NivelRegistroAviso || nivel = Configuracao.NivelRegistroErro)) {
        notificador := registro_execucao["notificador"]
        if IsObject(notificador)
            notificador(nivel, texto)
    }
}

; Linha tecnica do que foi observado no MV. O prefixo `MV: ` separa o que as
; primitivas mediram do que a tela narrou. O formato do tipo e conferido aqui
; porque tipo com espaco ou quebra partiria a linha; qual vocabulario e valido
; e assunto do gate textual, nao desta funcao.
RegistrarTecnico(tipo, dados := Map()) {
    if !(tipo is String) || !RegExMatch(tipo, "^[a-z][a-z0-9_]*$")
        throw ValueError("Tipo de registro tecnico invalido", "RegistrarTecnico", tipo)
    if !(dados is Map)
        throw ValueError("Dados do registro tecnico devem ser um Map", "RegistrarTecnico", tipo)

    linha := "MV: " tipo "."
    for chave, valor in dados {
        if !(valor is String || valor is Integer || valor is Float)
            throw ValueError("Valor de registro tecnico deve ser texto ou numero"
                , "RegistrarTecnico", chave)
        if (valor is String) {
            texto := StrReplace(StrReplace(StrReplace(valor, "`r", " "), "`n", " "), '"', "'")
            if (texto = "" || InStr(texto, " "))
                texto := '"' texto '"'
        } else {
            texto := valor
        }
        linha .= " " chave "=" texto
    }
    return Registrar(Configuracao.NivelRegistroDetalhe, linha, false)
}

; Contrato do item de log: rotulo e mensagem sao texto e obrigatorios; nivel e
; opcional, porque FormatarFalhaIntegridade formata uma linha de log com duas
; chaves. Quem exige nivel — a finalizacao do macro — confere a parte que so ele
; conhece, que sao os tres niveis aceitos.
ValidarItemRegistro(item, contexto) {
    if !(item is Map)
        throw ValueError("Item de registro invalido", contexto, item)
    if !item.Has("rotulo") || !item.Has("mensagem")
        throw ValueError("Item sem rotulo ou mensagem", contexto, item)
    if (Type(item["rotulo"]) != "String" || Type(item["mensagem"]) != "String")
        throw ValueError("Rotulo ou mensagem de item nao e texto", contexto, item)
    if item.Has("nivel") && Type(item["nivel"]) != "String"
        throw ValueError("Nivel de item nao e texto", contexto, item)
}

FormatarItemRegistro(item) {
    ValidarItemRegistro(item, "FormatarItemRegistro")
    return item["rotulo"] " | " item["mensagem"]
}

FormatarFalhaIntegridade(falha) {
    mensagem := falha["motivo"]
    if falha.Has("esperado")
        mensagem .= " (esperado " falha["esperado"] ", obtido " falha["obtido"] ")"

    return FormatarItemRegistro(Map(
        "rotulo", falha["caminho"],
        "mensagem", mensagem
    ))
}

; Le o cabecalho do bloco de itens no manifesto. Devolve texto vazio quando o
; manifesto nao traz um: quem chama decide o proprio padrao, porque o log em
; arquivo cai em <id> | <rotulo da categoria> e a tela repete esse mesmo padrao.
CabecalhoRegistroMacro(manifesto) {
    if !(manifesto is Map)
        return ""

    if !manifesto.Has("registro")
        return ""
    registro := manifesto["registro"]
    if !(registro is Map) || !registro.Has("cabeçalho")
        return ""

    return registro["cabeçalho"]
}

; Le o identificador principal do grupo no manifesto. Devolve texto vazio quando
; o manifesto nao traz um: quem chama decide o proprio padrao. O principal e o
; valor que a UI usa para desenhar a linha fina entre grupos (ex.: "Remessa 12345").
PrincipalRegistroMacro(manifesto) {
    if !(manifesto is Map)
        return ""

    if !manifesto.Has("registro")
        return ""
    registro := manifesto["registro"]
    if !(registro is Map) || !registro.Has("principal")
        return ""

    principal := registro["principal"]
    if Type(principal) != "String" || principal = ""
        return ""

    return principal
}

LinhaResumoMacro(categoria, resumo) {
    return RotuloCategoriaFinalizacao(categoria) (resumo = "" ? "" : " — " resumo)
}

GravarResultadoMacro(categoria, resumo, itens, manifesto) {
    Registrar(Configuracao.NivelRegistroDetalhe, LinhaResumoMacro(categoria, resumo))
    if !itens.Length
        return

    cabecalho := CabecalhoRegistroMacro(manifesto)
    if cabecalho = ""
        cabecalho := manifesto["id"] " | " RotuloCategoriaFinalizacao(categoria)
    Registrar(Configuracao.NivelRegistroDetalhe, cabecalho)
    for nivel in [
        Configuracao.NivelItemExigeAcao,
        Configuracao.NivelItemAviso,
        Configuracao.NivelItemInformativo
    ] {
        for item in itens {
            if (item["nivel"] = nivel)
                Registrar(Configuracao.NivelRegistroDetalhe, FormatarItemRegistro(item))
        }
    }
}

RotuloCategoriaFinalizacao(categoria) {
    switch categoria {
        case Configuracao.CategoriaOk: return "Concluído"
        case Configuracao.CategoriaOkComAvisos: return "Concluído com avisos"
        case Configuracao.CategoriaErro: return "Erro"
        case Configuracao.CategoriaParado: return "Parado"
    }
    throw ValueError("Categoria fora do contrato", "RotuloCategoriaFinalizacao", categoria)
}

PrefixarHorarioLog(texto) {
    return "[" FormatTime(, "HH:mm:ss") "] " texto
}

; Separador estruturado entre fluxos de tela. Vai ao log como etapa, para
; destacar inicio e fim no arquivo sem poluir a UI.
; Evento de fluxo de tela: o fluxo nao notifica a tela. Ele grava a linha no
; arquivo e devolve o fato, com os dados, para quem chamou; quem decide o que o
; operador ve, e com que texto, e o macro. `dados` sao pares que viram valor do
; evento e aparecem na linha do arquivo, que e o registro do que a tela fez. A
; ordem das chaves na linha e a de percurso do Map, que nao e a de insercao.
; Medido em 2.0.30: percorrer devolve as chaves em ordem de chave (7788, 9900,
; alpha, meio, zebra para chaves inseridas nessa ordem inversa).
RegistrarEvento(eventos, prefixo, tipo, dados := Map()) {
    evento := Map("tipo", tipo)
    linha := prefixo ": evento " tipo "."
    for chave, valor in dados {
        evento[chave] := valor
        linha .= " " chave "=" valor
    }
    Registrar(Configuracao.NivelRegistroDetalhe, linha)
    eventos.Push(evento)
}

RegistrarInicioFluxo(nome, detalhes := "") {
    texto := ">>> Fluxo de tela: " nome
    if (detalhes != "")
        texto .= " | " detalhes
    texto .= " | inicio"
    Registrar(Configuracao.NivelRegistroEtapa, texto)
}

RegistrarFimFluxo(nome, duracaoMs, detalhes := "") {
    texto := "<<< Fluxo de tela: " nome " | " duracaoMs " ms"
    if (detalhes != "")
        texto .= " | " detalhes
    texto .= " | fim"
    Registrar(Configuracao.NivelRegistroEtapa, texto)
}

; Escrita do log do macro: a linha ja vem formatada por Registrar e o
; destino vem do proprio estado do log. A falha avisa uma vez e desativa a
; gravacao.
EscreverLinhaRegistro(texto) {
    global registro_execucao

    caminho := registro_execucao["caminho"]
    try AnexarLinhaRegistro(caminho, texto)
    catch Any as erro {
        IndisponibilizarRegistro(caminho, erro)
    }
}

; API de escrita por caminho: funciona antes de IniciarRegistro e devolve
; sucesso/falha sem lancar, porque quem chama decide o fallback de interface.
; Nao avisa nem desativa: quem chama pode ter outro destino para a falha.
EscreverLinhaLog(caminho, texto) {
    if caminho = ""
        return false

    try AnexarLinhaRegistro(caminho, PrefixarHorarioLog(texto))
    catch Any {
        return false
    }
    return true
}

; Ultima tentativa da linha de rotulo quando o log em arquivo ja foi marcado
; indisponivel. Devolve verdadeiro quando gravou. Nao avisa e nao reativa a
; gravacao: quem chama decide o que fazer com a falha.
GravarLinhaResumoMacro(categoria, resumo) {
    global registro_execucao

    caminho := registro_execucao["caminho"]
    if caminho = ""
        return false

    return EscreverLinhaLog(caminho, LinhaResumoMacro(categoria, resumo))
}

GravarLogIntegridade(caminhoLog, falhas) {
    if !EscreverLinhaLog(caminhoLog, "Integridade do runtime: falha")
        return false
    for falha in falhas
        if !EscreverLinhaLog(caminhoLog, FormatarFalhaIntegridade(falha))
            return false
    return true
}

; Anexa a linha como recebida, criando a pasta do arquivo. O prefixo de
; horario e responsabilidade de quem formata: o log por macro ja o traz em
; Registrar, e o log de integridade tem cabecalho proprio.
AnexarLinhaRegistro(caminho, linha) {
    ; SplitPath devolve nome no segundo parametro e diretorio no terceiro: com
    ; &pasta no segundo, DirCreate criava uma pasta com o nome do arquivo e a
    ; gravacao seguinte falhava.
    SplitPath(caminho, , &pasta)
    DirCreate(pasta)
    arquivo := FileOpen(caminho, "a", Configuracao.CodificacaoUtf8)
    try arquivo.WriteLine(linha)
    finally arquivo.Close()
}

IndisponibilizarRegistro(caminho, erro) {
    global registro_execucao

    if registro_execucao["indisponivel"]
        return

    registro_execucao["indisponivel"] := true
    ; O caminho e preservado: Registrar ja nao escreve enquanto indisponivel
    ; estiver verdadeiro, e a ultima tentativa da linha de rotulo depende dele.
    ; A unica coisa que o caminho vazio impedia era essa tentativa.
    mensagem := "Nao foi possivel gravar o log em " caminho ": " erro.Message
    AdicionarItem(Configuracao.NivelItemAviso, "Log em arquivo indisponivel", mensagem)

    notificador := registro_execucao["notificador"]
    if IsObject(notificador)
        notificador(Configuracao.NivelRegistroAviso, mensagem)
}

NovoCaminhoLog(pastaMacro, id, carimbo) {
    caminho := pastaMacro "\" id "_" carimbo ".txt"
    tentativa := 1
    while FileExist(caminho) {
        caminho := pastaMacro "\" id "_" carimbo "_" Format("{:02}", tentativa) ".txt"
        tentativa += 1
    }
    return caminho
}

; ─── Diario de execucao ───────────────────────────────────────────────────
; Fatos confirmados no MV durante o macro. O fluxo de tela registra o fato na
; hora da acao (com o contexto de log ativo) e o diario guarda a lista. So no
; erro fatal (ou na parada) o macro converte os fatos em itens da UI; no
; caminho normal ficam os itens de hoje. Fluxo de tela nao fala com a UI.
; O estado vive em registro_execucao["diario"], encapsulado neste arquivo, para
; que nenhum consumidor precise tocar no Map.

ZerarDiario() {
    global registro_execucao
    registro_execucao["diario"] := []
}

; Registra um fato confirmado. O contexto ativo completa os identificadores
; ausentes; dados explicitos nao vazios prevalecem. A linha fica no arquivo e
; o fato no diario para que o rastro sobreviva a um fatal posterior.
RegistrarFato(tipo, dados := Map()) {
    global registro_execucao

    if !(dados is Map)
        throw ValueError("Dados do fato devem ser um Map", "RegistrarFato", tipo)

    evento := Map("tipo", tipo)
    if ContextoRegistroAtivo() {
        contexto := ContextoRegistroAtual()
        for chave, valor in contexto
            evento[chave] := valor
    }
    linha := "Diario: fato " tipo "."
    for chave, valor in dados {
        if (Type(valor) = "String" && valor = "" && evento.Has(chave))
            continue
        evento[chave] := valor
    }
    for chave, valor in evento {
        if (chave = "tipo")
            continue
        linha .= " " chave "=" valor
    }
    Registrar(Configuracao.NivelRegistroDetalhe, linha)
    registro_execucao["diario"].Push(evento)
}

; Devolve copia independente dos fatos acumulados.
FatosDoDiario() {
    global registro_execucao
    copia := []
    for fato in registro_execucao["diario"]
        copia.Push(fato.Clone())
    return copia
}

; Devolve somente os fatos ainda nao consumidos. O cursor e o numero de fatos
; ja lidos; o retorno traz o proximo cursor para a chamada seguinte. Fatos
; criados depois da chamada entram no lote seguinte, e nao sao perdidos.
FatosDoDiarioDesde(indice) {
    global registro_execucao
    if (Type(indice) != "Integer" || indice < 0)
        throw ValueError("Indice do diario deve ser inteiro nao negativo", "FatosDoDiarioDesde", indice)
    diario := registro_execucao["diario"]
    if indice > diario.Length
        indice := diario.Length
    fatos := []
    while (indice < diario.Length) {
        indice += 1
        fatos.Push(diario[indice].Clone())
    }
    return Map("fatos", fatos, "proximo", indice)
}

; ─── Poda de logs antigos ──────────────────────────────────────────────────
; A poda so roda depois de criar o arquivo atual e nunca o remove.
PodarLogsMacro(pastaMacro, id, caminhoAtual) {
    try {
        SplitPath(caminhoAtual, &nomeAtual)
        while (ContarLogsMacro(pastaMacro, id) > Configuracao.LimiteLogsRetidosPorMacro) {
            maisAntigo := ""
            maisAntigoNome := ""
            Loop Files, pastaMacro "\" id "_*.txt" {
                VerificarParada()
                if (A_LoopFileName = nomeAtual)
                    continue
                SplitPath(A_LoopFileFullPath, &nomeArquivo)
                if (maisAntigo != "" && StrCompare(nomeArquivo, maisAntigoNome, true) >= 0)
                    continue
                maisAntigo := A_LoopFileFullPath
                maisAntigoNome := nomeArquivo
            }
            if (maisAntigo = "")
                break
            FileDelete(maisAntigo)
        }
    } catch {
        ; Poda e melhor esforco.
    }
}

ContarLogsMacro(pastaMacro, id) {
    total := 0
    Loop Files, pastaMacro "\" id "_*.txt" {
        VerificarParada()
        total += 1
    }
    return total
}

; Versoes anteriores guardavam o arquivo atual e os backups diretamente em logs/.
MigrarLogsLegados(raiz, id, pastaMacro) {
    MigrarArquivoLogLegado(raiz "\" id ".txt", pastaMacro, id)
    MigrarArquivoLogLegado(pastaMacro "\" id ".txt", pastaMacro, id)
    arquivos := []
    Loop Files, raiz "\" id "_*.txt" {
        VerificarParada()
        arquivos.Push(A_LoopFileName)
    }
    for arquivo in arquivos
        MigrarArquivoLogLegado(raiz "\" arquivo, pastaMacro, id, arquivo)
}

MigrarArquivoLogLegado(origem, pastaMacro, id, nomeDestino := "") {
    if !FileExist(origem)
        return
    if (nomeDestino = "") {
        carimbo := FormatTime(FileGetTime(origem, "M"), "yyyy-MM-dd_HH-mm-ss")
        destino := NovoCaminhoLog(pastaMacro, id, carimbo)
    } else {
        destino := pastaMacro "\" nomeDestino
        if FileExist(destino)
            return
    }
    try FileMove(origem, destino)
}
