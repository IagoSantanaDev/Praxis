; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
registro_execucao := Map(
    "caminho", "",
    "notificador", "",
    "iniciado", false,
    "indisponivel", false
)

DefinirNotificadorRegistro(funcao) {
    global registro_execucao
    registro_execucao["notificador"] := funcao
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
    id := MacroAtual()
    if !IdMacroValido(id)
        throw ValueError("Id de macro invalido para nome de arquivo", "IniciarRegistro", id)

    versao := IsSet(praxis_versao) ? praxis_versao : ""
    caminho := raiz "\" id ".txt"

    ; Retencao de auditoria: antes de sobrescrever o log atual, rotaciona
    ; o arquivo existente para <id>_<timestamp>.txt e preserva os ultimos
    ; RETENCAO_LOGS_POR_MACRO arquivos por macro. Assim cada execucao
    ; continua tendo seu <id>.txt (contrato 1.5), mas o historico nao e
    ; apagado. Falha de rotacao nao bloqueia a abertura do log novo.
    RotacionarLogAnterior(raiz, id, caminho)

    registro_execucao["caminho"] := caminho
    registro_execucao["iniciado"] := true

    try {
        DirCreate(raiz)
        arquivo := FileOpen(caminho, "w", Configuracao.CodificacaoUtf8)
        try {
            arquivo.WriteLine(versao)
            arquivo.WriteLine(id " — " FormatTime(, "dd/MM/yyyy HH:mm:ss"))
        } finally {
            arquivo.Close()
        }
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

Registrar(nivel, texto, notificarUI := true) {
    global registro_execucao

    if (nivel != Configuracao.NivelRegistroDetalhe
        && nivel != Configuracao.NivelRegistroEtapa
        && nivel != Configuracao.NivelRegistroAviso
        && nivel != Configuracao.NivelRegistroErro)
        throw ValueError("Nivel de registro invalido", "Registrar", nivel)
    if !registro_execucao["iniciado"]
        return false

    if !registro_execucao["indisponivel"]
        EscreverLinhaRegistro(PrefixarHorarioLog(texto))

    if (notificarUI && (nivel = Configuracao.NivelRegistroAviso || nivel = Configuracao.NivelRegistroErro)) {
        notificador := registro_execucao["notificador"]
        if IsObject(notificador)
            notificador(nivel, texto)
    }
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

; Rotação de auditoria: preserva o log anterior com timestamp e mantém apenas
; os Configuracao.LimiteLogsRetidosPorMacro arquivos mais recentes por macro.
; Nenhum erro aqui interrompe a abertura do log novo.

RotacionarLogAnterior(raiz, id, caminhoAtual) {
    try {
        if !FileExist(caminhoAtual)
            return

        carimbo := FormatTime(FileGetTime(caminhoAtual, "M"), "yyyy-MM-dd_HH-mm-ss")
        destino := raiz "\" id "_" carimbo ".txt"

        ; O carimbo tem resolucao de segundo e duas execucoes caem no mesmo
        ; segundo com frequencia; o FileMove abaixo sobrescreve o destino, e o
        ; backup anterior sumia em vez de acumular. O sufixo numerico sobe ate
        ; achar um nome livre, o que torna a rotacao unica sem depender de
        ; A_TickCount (que tambem repete dentro da mesma milissegunda).
        tentativa := 1
        while FileExist(destino) {
            destino := raiz "\" id "_" carimbo "_" Format("{:02}", tentativa) ".txt"
            tentativa += 1
        }

        FileMove(caminhoAtual, destino, 1)
    } catch {
        ; Rotacao e melhor esforco: o log novo ainda abre com "w".
    }

    ; Poda: mantem os mais recentes. O arquivo atual ja foi movido, entao
    ; tudo que casa com <id>_*.txt e backup.
    ;
    ; A lista e refeita a cada volta em vez de ser mantida e encurtada: em
    ; AutoHotkey v2.0.30 Array nao tem Sort, Remove, Insert nem SetLength
    ; (medido), e a versao que dependia de Remove apagava um arquivo e engole
    ; a excecao no catch, de modo que os backups cresciam um por execucao.
    try {
        while (ContarBackupsRotacionados(raiz, id) > Configuracao.LimiteLogsRetidosPorMacro - 1) {
            maisAntigo := ""
            maisAntigoData := 0
            Loop Files, raiz "\" id "_*.txt" {
                data := FileGetTime(A_LoopFileFullPath, "M")
                if (data = "" || (maisAntigo != "" && data >= maisAntigoData))
                    continue
                maisAntigo := A_LoopFileFullPath
                maisAntigoData := data
            }
            if (maisAntigo = "")
                break
            FileDelete(maisAntigo)
        }
    } catch {
        ; Poda e melhor esforco.
    }
}

ContarBackupsRotacionados(raiz, id) {
    total := 0
    Loop Files, raiz "\" id "_*.txt"
        total += 1
    return total
}
