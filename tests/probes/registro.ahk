#Requires AutoHotkey v2.0
#SingleInstance Off

#Include ..\..\lib\base\configuracao.ahk
#Include *i ..\..\build\generated\Praxis_Version.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk

probe_macro_id := "registro_probe"
probe_pid := DllCall("GetCurrentProcessId")
probe_pasta := A_Temp "\PraxisV3-registro-" probe_pid "-" A_TickCount
probe_bloqueio := probe_pasta "-arquivo"
probe_marcador := A_Temp "\Praxis\registro-" A_ScriptHwnd ".txt"
probe_notificacoes := []
probe_itens := []
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

; A versao vem da global gerada pelo build, e o probe a inclui de proposito:
; sem o artefato, IsSet e falso dos dois lados e a comparacao passa por
; construcao. O probe nao planta valor — sobrescrever a global aqui provaria
; um numero que nenhum build produz. O que se prova e a regra: linha 1 = versao.
probe_versao := IsSet(praxis_versao) ? praxis_versao : ""

try {
    DefinirNotificadorRegistro(ReceberRegistro)
    IniciarRegistroNaPasta(probe_pasta)
    textoDetalhe := "detalhe com " Chr(231) "ao"
    Registrar("detalhe", textoDetalhe)
    Registrar("etapa", "Abrindo tela")
    Registrar("aviso", "Conta devolvida")
    Registrar("erro", "Falha controlada")

    caminho := probe_pasta "\" probe_macro_id ".txt"
    conteudo := FileRead(caminho, "UTF-8")
    bytes := FileRead(caminho, "RAW")
    if (bytes.Size < 3 || NumGet(bytes, 0, "UChar") != 0xEF
        || NumGet(bytes, 1, "UChar") != 0xBB || NumGet(bytes, 2, "UChar") != 0xBF)
        throw Error("Arquivo nao comecou com BOM UTF-8")
    if InStr(conteudo, Chr(0xFEFF))
        throw Error("BOM UTF-8 duplicado dentro do arquivo")
    linhas := StrSplit(conteudo, "`n")
    if (RTrim(linhas[1], "`r") != probe_versao)
        throw Error("Linha 1 do log nao recebeu a versao da global")
    if !RegExMatch(conteudo, "m)^registro_probe — \d{2}/\d{2}/\d{4} \d{2}:\d{2}:\d{2}\r?$")
        throw Error("Cabecalho de execucao ausente ou invalido")
    for linha in [textoDetalhe, "Abrindo tela", "Conta devolvida", "Falha controlada"] {
        if !InStr(conteudo, "] " linha)
            throw Error("Linha de registro ausente: " linha)
    }
    if !RegExMatch(conteudo, "m)^\[\d{2}:\d{2}:\d{2}\] .+\r?$")
        throw Error("Timestamp ausente em uma linha")

    if (probe_notificacoes.Length != 2)
        throw Error("Callback deveria receber apenas aviso e erro")
    if (probe_notificacoes[1]["nivel"] != "aviso"
        || probe_notificacoes[1]["texto"] != "Conta devolvida"
        || probe_notificacoes[2]["nivel"] != "erro"
        || probe_notificacoes[2]["texto"] != "Falha controlada")
        throw Error("Callback recebeu dados incorretos")

    item := Map("nivel", "aviso", "rotulo", "Conta 12345678", "mensagem", "devolvida")
    if (FormatarItemRegistro(item) != "Conta 12345678 | devolvida")
        throw Error("Formatacao de item incorreta")

    ; A API por caminho nao passa por Registrar: cria a pasta, nao notifica
    ; ninguem e nao desativa a gravacao, porque quem chama decide o fallback.
    caminhoApi := probe_pasta "\api\linha.txt"
    if !EscreverLinhaLog(caminhoApi, "escrita direta")
        throw Error("EscreverLinhaLog devolveu falso em caminho gravavel")
    if !EscreverLinhaLog(caminhoApi, "segunda linha")
        throw Error("EscreverLinhaLog devolveu falso ao anexar")
    conteudoApi := FileRead(caminhoApi, "UTF-8")
    if !RegExMatch(conteudoApi, "m)^\[\d{2}:\d{2}:\d{2}\] escrita direta\r?$")
        throw Error("Linha escrita por caminho nao recebeu timestamp")
    if (StrSplit(RTrim(conteudoApi, "`r`n"), "`n").Length != 2)
        throw Error("EscreverLinhaLog nao anexou: substituiu a linha anterior")
    if (probe_notificacoes.Length != 2 || probe_itens.Length)
        throw Error("Escrita por caminho disparou aviso ou item do log do macro")
    if (registro_execucao["caminho"] != caminho)
        throw Error("Escrita por caminho mexeu no destino do log do macro")
    if !EscreverLinhaLog(caminhoApi, "depois de falha alheia")
        throw Error("Escrita por caminho parou depois de falha alheia")
    if EscreverLinhaLog("", "sem caminho")
        throw Error("EscreverLinhaLog aceitou caminho vazio")
    probe_arquivo := probe_pasta "\api\bloqueio.txt"
    FileAppend("bloqueio", probe_arquivo, "UTF-8")
    if EscreverLinhaLog(probe_arquivo "\filho.txt", "sob arquivo comum")
        throw Error("EscreverLinhaLog aceitou caminho sob arquivo comum")
    if (probe_notificacoes.Length != 2 || probe_itens.Length)
        throw Error("Falha por caminho disparou aviso ou item do log do macro")

    IniciarRegistroNaPasta(probe_pasta)
    conteudo := FileRead(caminho, "UTF-8")
    linhas := StrSplit(conteudo, "`n")
    if (RTrim(linhas[1], "`r") != probe_versao) || InStr(conteudo, probe_macro_id "`n" probe_macro_id)
        throw Error("Nova execucao nao substituiu arquivo anterior")

    ; Retencao de auditoria: cada execucao rotaciona o <id>.txt anterior para
    ; <id>_<carimbo>.txt e a poda deixa RETENCAO_LOGS_POR_MACRO - 1 backups.
    ; O caso existe porque a primeira versao da poda usava Array.Sort e
    ; Array.Remove, que nao existem no AutoHotkey v2.0.30 (medido): lancavam
    ; dentro de um catch mudo, apagavam um arquivo por execucao e a retencao
    ; nunca acontecia sem nenhum sinal. O que este caso prova e a contagem, nao
    ; a ordem por data de modificacao — todos os arquivos caem no mesmo
    ; segundo, entao o desempate por data fica sem prova offline.
    Loop 9 {
        IniciarRegistroNaPasta(probe_pasta)
    }
    ; Estouro de uma vez: e o que separa a poda que apaga ate o limite da que
    ; apaga um e engole a excecao. Numa execucao por vez as duas dao a mesma
    ; contagem, e o caso passaria com o defeito dentro — medido.
    Loop 6
        FileAppend("estouro", probe_pasta "\" probe_macro_id "_estouro-" A_Index ".txt", "UTF-8")
    if (ContarArquivos(probe_pasta, probe_macro_id "_*.txt")
        != (Configuracao.LimiteLogsRetidosPorMacro - 1) + 6)
        throw Error("O preparo do estouro nao deixou os backups que deveria")
    IniciarRegistroNaPasta(probe_pasta)
    backups := ContarArquivos(probe_pasta, probe_macro_id "_*.txt")
    if (backups != Configuracao.LimiteLogsRetidosPorMacro - 1)
        throw Error("Poda deixou " backups " backup(s) e o limite e "
            (Configuracao.LimiteLogsRetidosPorMacro - 1))
    if !FileExist(caminho)
        throw Error("Rotacao levou embora o log da execucao corrente")
    if InStr(FileRead(caminho, "UTF-8"), probe_versao) = 0
        throw Error("Log corrente nao tem a versao na primeira linha")

    probe_macro_id := "../fora"
    invalid_id_rejected := false
    try IniciarRegistroNaPasta(probe_pasta)
    catch ValueError
        invalid_id_rejected := true
    if !invalid_id_rejected
        throw Error("Id de macro invalido foi aceito")

    ; Contrato vigente (decisao 1.13): o log em arquivo, quando nao esta ativo
    ; ou indisponivel, cala. Registrar devolve false e nao lanca, e nenhum dos
    ; 93 chamadores de Registrar usa o retorno. O probe afirma o retorno e a
    ; ausencia da linha no arquivo, em vez de esperar uma excecao.
    if (Registrar("detalhe", "nao deve gravar no arquivo anterior") !== false)
        throw Error("Registro inativo devolveu valor diferente de false")
    if InStr(FileRead(caminho, "UTF-8"), "nao deve gravar no arquivo anterior")
        throw Error("Registro anterior permaneceu ativo apos id invalido")

    invalid_level_rejected := false
    try Registrar("surpresa", "nao permitido")
    catch ValueError
        invalid_level_rejected := true
    if !invalid_level_rejected
        throw Error("Nivel de registro invalido foi aceito")

    probe_macro_id := "registro_probe"
    FileAppend("bloqueio", probe_bloqueio, "UTF-8")
    probe_notificacoes := []
    probe_itens := []
    IniciarRegistroNaPasta(probe_bloqueio)
    Registrar("detalhe", "macro continua apos falha de criacao")
    if (probe_notificacoes.Length != 1 || probe_itens.Length != 1)
        throw Error("Falha de criacao deveria avisar e adicionar um item uma vez")
    if (probe_notificacoes[1]["nivel"] != "aviso"
        || probe_itens[1]["nivel"] != "aviso"
        || probe_itens[1]["rotulo"] != "Log em arquivo indisponivel"
        || probe_itens[1]["mensagem"] != probe_notificacoes[1]["texto"])
        throw Error("Falha de criacao nao produziu aviso e item esperados")
    if !InStr(probe_notificacoes[1]["texto"], probe_bloqueio "\" probe_macro_id ".txt")
        throw Error("Aviso de falha de criacao nao informou o caminho")
    if !RegExMatch(probe_notificacoes[1]["texto"], ":\s+\(\d+\)\s+\S")
        throw Error("Aviso de falha de criacao nao informou causa do Windows")

    FileDelete(probe_bloqueio)
    probe_notificacoes := []
    probe_itens := []
    IniciarRegistroNaPasta(probe_pasta)
    caminho := probe_pasta "\" probe_macro_id ".txt"
    FileDelete(caminho)
    DirCreate(caminho)
    Registrar("detalhe", "macro continua apos falha de append")
    if (probe_notificacoes.Length != 1 || probe_itens.Length != 1)
        throw Error("Falha de append deveria avisar e adicionar um item uma vez")
    if (probe_itens[1]["mensagem"] != probe_notificacoes[1]["texto"])
        throw Error("Item de falha de append divergiu do aviso da UI")
    if !InStr(probe_notificacoes[1]["texto"], caminho)
        throw Error("Aviso de falha de append nao informou o caminho")
    if !RegExMatch(probe_notificacoes[1]["texto"], ":\s+\(\d+\)\s+\S")
        throw Error("Aviso de falha de append nao informou causa do Windows")

    DirDelete(caminho)
    FileAppend("sentinela`n", caminho, "UTF-8")
    FileSetAttrib("+R", caminho)
    Registrar("etapa", "nao tentar gravar novamente")
    if (probe_notificacoes.Length != 1 || probe_itens.Length != 1)
        throw Error("Falha de append repetiu aviso ou item")
    if (FileRead(caminho, "UTF-8") != "sentinela`n")
        throw Error("Registro tentou gravar novamente apos falha")

    ; Ultima tentativa da linha de rotulo: e a unica escrita que continua
    ; depois do log marcado indisponivel, porque nao passa por Registrar.
    if (registro_execucao["caminho"] != caminho)
        throw Error("Falha do log nao preservou o caminho para a ultima tentativa")
    FileSetAttrib("+R", caminho)
    if GravarLinhaResumoMacro("ok_com_avisos", "3 processadas")
        throw Error("Ultima tentativa aceitou caminho que continua bloqueado")
    conteudoBloqueado := FileRead(caminho, "UTF-8")
    if (conteudoBloqueado != "sentinela`n")
        throw Error("Ultima tentativa gravou em arquivo que segue bloqueado")

    ; Destravado o mesmo caminho, a ultima tentativa passa a gravar: e o caso
    ; que a decisao do log indisponivel cobre.
    FileSetAttrib("-R", caminho)
    if !GravarLinhaResumoMacro("ok_com_avisos", "3 processadas")
        throw Error("Ultima tentativa nao gravou depois do caminho destravar")
    conteudoFinal := FileRead(caminho, "UTF-8")
    ; O arquivo foi criado com BOM pelo IniciarRegistro; o sentinela e a linha
    ; inteira e a retentativa tem de aparecer depois dela, nao colada nela.
    if !InStr(conteudoFinal, "sentinela")
        throw Error("Ultima tentativa substituiu o conteudo anterior em vez de anexar")
    if !InStr(conteudoFinal, "sentinela`n[" FormatTime(, "HH:mm:ss") "] Concluído com avisos — 3 processadas")
        throw Error("Ultima tentativa nao anexou a linha de rotulo depois da linha existente: " conteudoFinal)

    caminhoAnterior := registro_execucao["caminho"]
    for raizInvalida in [123, ""] {
        rejeitada := false
        try IniciarRegistroNaPasta(raizInvalida)
        catch ValueError
            rejeitada := true
        if !rejeitada || (registro_execucao["caminho"] != caminhoAnterior)
            throw Error("Raiz invalida alterou o estado do registro")
    }
} catch as erro {
    ; Sem isso a thread morre em dialogo e o marcador nunca aparece: em runner
    ; headless a falha vira "sem arquivo", sem dizer o que quebrou.
    RegistrarFalhaProbe(erro)
} finally {
    if FileExist(probe_bloqueio)
        FileDelete(probe_bloqueio)
    if DirExist(probe_pasta) {
        Loop Files, probe_pasta "\*", "R"
            FileSetAttrib("-R", A_LoopFileFullPath)
        DirDelete(probe_pasta, true)
    }
}

FileAppend("OK: registro`n", probe_marcador, "UTF-8")
if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: registro")
ExitApp()

MacroAtual() {
    global probe_macro_id
    return probe_macro_id
}

ReceberRegistro(nivel, texto) {
    global probe_notificacoes
    probe_notificacoes.Push(Map("nivel", nivel, "texto", texto))
}

AdicionarItem(nivel, rotulo, mensagem) {
    global probe_itens
    probe_itens.Push(Map("nivel", nivel, "rotulo", rotulo, "mensagem", mensagem))
}

; AutoHotkey v2.0.30 nao tem Array de arquivos: `Loop Files` e a forma que
; responde (medido). `for x in <padrao>` devolve "Value not enumerable".
ContarArquivos(raiz, padrao) {
    total := 0
    Loop Files, raiz "\" padrao
        total += 1
    return total
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: registro`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
