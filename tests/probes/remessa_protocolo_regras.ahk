#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ajudantes.ahk

; Regras do macro de remessa por protocolo: o que o operador pode digitar, como
; o rotulo do tipo vira a chave que a tela entende, e como a coleta da baixa se
; separa por convenio. O probe nao abre MV: ele mede as regras puras.
;
; A tabela das recusas e da tela, em ffcv_remessa/auxiliares.ahk, e quem a
; prova e o probe da tela; as regras do macro a consultam, entao o auxiliar
; entra aqui como include.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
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
#Include ..\..\lib\macros\remessa_protocolo\regras.ahk

probe_marcador := A_Temp "\Praxis\remessa_protocolo_regras-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

; Array e Map comparam por identidade no AutoHotkey, entao a conferencia passa
; pelo texto dos valores. Scalar continua comparado pelo valor.
ConferirIgual(obtido, esperado, contexto) {
    if (obterTexto(obtido) != obterTexto(esperado))
        throw Error("Divergencia em " contexto ": obtido " obterTexto(obtido)
            ", esperado " obterTexto(esperado))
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

EsperarValueErrorComTrecho(acao, trecho) {
    capturado := false
    try {
        acao.Call()
    } catch ValueError as erro {
        capturado := true
        if !InStr(erro.Message, trecho)
            throw Error("Erro sem o trecho esperado (" trecho "): " erro.Message)
    }
    if !capturado
        throw Error("Era esperado erro contendo: " trecho)
}

Linha(protocolo, conta, convenio, devolvido := 0) {
    return Map("protocolo", protocolo, "conta", conta
        , "convenio", convenio, "devolvido", devolvido, "recebido", 1)
}

try {
    ; ─── Lista de protocolos ─────────────────────────────────────────────────
    ; A lista vem colada do MOV DOC: virgula, espaco e linha em branco nao contam.
    ; A regra e a compartilhada, provada com o mesmo nome no probe da baixa.
    ConferirIgual(ListaDeProtocolos("99887766,44556677")
        , ["99887766", "44556677"], "virgula separa")
    ConferirIgual(ListaDeProtocolos(" 99887766 , , 44556677 ,")
        , ["99887766", "44556677"], "espaco e vazio sao ignorados")
    ConferirIgual(ListaDeProtocolos(" 0012345 , 1234567 ").Length, 2, "zeros a esquerda sobrevivem")
    ConferirIgual(ListaDeProtocolos("1234567").Length, 1, "um protocolo so")

    listaNaoTextual := Map("entrada", "não textual")
    EsperarValueErrorComTrecho(() => ListaDeProtocolos(listaNaoTextual)
        , "Informe ao menos um protocolo")
    EsperarValueErrorContexto(() => ListaDeProtocolos("")
        , "Informe ao menos um protocolo", "ListaDeProtocolos", "", true)
    EsperarValueErrorContexto(() => ListaDeProtocolos(" , , ")
        , "Informe ao menos um protocolo", "ListaDeProtocolos", " , , ", true)
    minimoProtocolo := Configuracao.DigitosProtocoloMin
    mensagemProtocoloInvalido := "Protocolo deve conter somente digitos e no minimo " minimoProtocolo " caracteres"
    EsperarValueErrorContexto(() => ListaDeProtocolos("123456")
        , mensagemProtocoloInvalido, "ListaDeProtocolos", "123456", true)
    EsperarValueErrorContexto(() => ListaDeProtocolos("9988776a")
        , mensagemProtocoloInvalido, "ListaDeProtocolos", "9988776a", true)
    ; Decisao sua: protocolo repetido e recusado nos dois macros.
    EsperarValueErrorContexto(() => ListaDeProtocolos("99887766, 99887766")
        , "A lista contem protocolo duplicado", "ListaDeProtocolos", "99887766", true)

    ; ─── Tipo de conta ──────────────────────────────────────────────────────
    ; O formulario fala "Internamento" e a tela fala "Hospitalar": quem traduz
    ; e esta regra, e nenhuma das duas tabelas pode inventar chave sozinha.
    ConfirmarTiposConhecidosPelaTela()
    ConferirIgual(ChaveTipoContaRemessa("Ambulatório"), "ambulatorio", "rotulo ambulatorio")
    ConferirIgual(ChaveTipoContaRemessa("Emergência"), "emergencia", "rotulo emergencia")
    ConferirIgual(ChaveTipoContaRemessa("Internamento"), "internamento", "rotulo internamento")
    EsperarValueErrorComTrecho(() => ChaveTipoContaRemessa("Hospitalar"), "Tipo de conta fora do contrato")

    ; ─── Contas da remessa ───────────────────────────────────────────────────
    ; Devolvida nao entra, e o convenio com mais contas alimenta a tela.
    contas := ContasDaRemessa([
        Linha("99887766", "1", "7788"),
        Linha("44556677", "2", "7788"),
        Linha("99887766", "3", "9900"),
        Linha("44556677", "4", "9900", 1)
    ])
    ConferirIgual(contas["convenio"], "7788", "predominante por contagem")
    ConferirIgual(contas["contas"].Length, 2, "so o predominante entra")
    ConferirIgual(contas["fora"].Length, 1, "a devolvida nem conta como fora")
    ConferirIgual(contas["fora"][1]["conta"], "3", "conta de outro convenio")

    ; Empate: fica o convenio que apareceu primeiro, nao o maior nem o primeiro
    ; do mapa.
    empate := ContasDaRemessa([
        Linha("99887766", "1", "9900"),
        Linha("44556677", "2", "7788")
    ])
    ConferirIgual(empate["convenio"], "9900", "empate fica com o primeiro da coleta")
    ConferirIgual(empate["contas"].Length, 1, "empate manda so a conta do primeiro")
    ConferirIgual(empate["fora"].Length, 1, "empate deixa a outra de fora")

    ; Tudo devolvido nao tem predominante: convenio vazio e nenhuma conta.
    vazio := ContasDaRemessa([Linha("99887766", "1", "7788", 1)])
    ConferirIgual(vazio["convenio"], "", "sem conta nao ha convenio predominante")
    ConferirIgual(vazio["contas"].Length, 0, "sem conta nao entra nada")
    ConferirIgual(ContasDaRemessa([])["contas"].Length, 0, "coleta vazia")

    ; ─── Grupos ─────────────────────────────────────────────────────────────
    ; Uma remessa por protocolo: um grupo por protocolo. Tudo junto: um grupo so,
    ; com as linhas de todos na ordem digitada.
    porProtocolo := [
        Map("protocolo", "99887766", "linhas", [Linha("99887766", "1", "7788")
            , Linha("99887766", "2", "7788")], "devolvidas", [], "eventos", []),
        Map("protocolo", "44556677", "linhas", [Linha("44556677", "3", "7788")]
            , "devolvidas", [], "eventos", [])
    ]
    umAUm := GruposDeEnvio(porProtocolo, true)
    ConferirIgual(umAUm.Length, 2, "uma remessa por protocolo da um grupo por protocolo")
    ConferirIgual(umAUm[1]["linhas"].Length, 2, "o primeiro grupo traz as linhas do primeiro")
    ConferirIgual(umAUm[2]["protocolos"][1], "44556677", "grupo indica o protocolo")

    ; Uma remessa por conta: um grupo por conta, com a conta repetida na grade e a
    ; devolvida de fora; os avisos do protocolo ficam so no primeiro grupo dele.
    porConta := GruposDeEnvio([
        Map("protocolo", "99887766", "linhas", [Linha("99887766", "1", "7788")
            , Linha("99887766", "1", "7788"), Linha("99887766", "2", "9900")
            , Linha("99887766", "9", "7788", 1)], "devolvidas", ["9"], "eventos", []),
        Map("protocolo", "44556677", "linhas", [Linha("44556677", "1", "7788")]
            , "devolvidas", [], "eventos", [])
    ], false, true)
    ConferirIgual(porConta.Length, 3, "uma por conta: a repetida e a devolvida nao viram grupo")
    ConferirIgual(porConta[2]["linhas"][1]["convenio"], "9900", "o grupo leva o convenio da propria conta")
    ConferirIgual(porConta[1]["protocolosInfo"].Length, 1, "o primeiro grupo do protocolo leva os avisos")
    ConferirIgual(porConta[2]["protocolosInfo"].Length, 0, "o segundo grupo do mesmo protocolo nao repete os avisos")
    ConferirIgual(porConta[3]["protocolosInfo"].Length, 1, "o outro protocolo leva os proprios avisos")
    ConferirIgual(porConta[3]["linhas"][1]["conta"], "1"
        , "a mesma conta em outro protocolo segue o caminho normal")
    ConferirIgual(GruposDeEnvio(porProtocolo, true, true).Length, 3
        , "uma conta prevalece sobre um protocolo")
    ConferirIgual(DeveFecharTelaDaRemessa(true, Map("fechar", false), Map("recusadas", [])), true
        , "um grupo por remessa fecha a tela sempre")

    junto := GruposDeEnvio(porProtocolo, false)
    ConferirIgual(junto.Length, 1, "tudo junto da um grupo so")
    ConferirIgual(junto[1]["linhas"].Length, 3, "tudo junto junta as linhas de todos")
    ConferirIgual(junto[1]["linhas"][1]["conta"], "1", "tudo junto comeca pelo primeiro protocolo")
    ConferirIgual(junto[1]["linhas"][3]["conta"], "3", "tudo junto guarda a ordem digitada")
    ConferirIgual(junto[1]["protocolos"].Length, 2, "tudo junto guarda os protocolos todos")

    ; ─── Remessa, competencia e o par de datas ───────────────────────────────
    ConferirIgual(ValidarRemessaUnica(""), "", "remessa vazia e ausencia, nao erro")
    ConferirIgual(ValidarRemessaUnica(" 518974 "), "518974", "remessa aceita com espaco")
    EsperarValueErrorComTrecho(() => ValidarRemessaUnica("51897"), "A remessa deve conter somente digitos")
    EsperarValueErrorComTrecho(() => ValidarRemessaUnica("51897a"), "A remessa deve conter somente digitos")

    ConferirIgual(ValidarCompetenciaRemessa(""), "", "competencia vazia")
    ConferirIgual(ValidarCompetenciaRemessa(" 10/2026 "), "10/2026", "competencia mm/aaaa")
    ; A tela de competencia e input month, e o navegador entrega `AAAA-MM`.
    ConferirIgual(ValidarCompetenciaRemessa("2026-10"), "10/2026", "AAAA-MM vira mm/aaaa")
    EsperarValueErrorComTrecho(() => ValidarCompetenciaRemessa("10-2026"), "A competencia deve vir como mm/aaaa")
    ; A competencia e so mes e ano: dd/mm/aaaa tem o dia a mais e e recusado.
    EsperarValueErrorComTrecho(() => ValidarCompetenciaRemessa("01/10/2026"), "A competencia deve vir como mm/aaaa")

    semData := ValidarDatasDoMacro("", "")
    ConferirIgual(semData["fechar"], false, "sem data nao ha fechamento")
    comData := ValidarDatasDoMacro("01/02/2026", "10/02/2026")
    ConferirIgual(comData["fechar"], true, "com as duas datas ha fechamento")
    ConferirIgual(comData["entrega"], "01/02/2026", "a entrega volta como digitada")
    datasIso := ValidarDatasDoMacro("2026-02-01", "2026-02-10")
    ConferirIgual(datasIso["entrega"], "01/02/2026", "a entrega ISO vira dd/mm/aaaa")
    ConferirIgual(datasIso["vencimento"], "10/02/2026", "o vencimento ISO vira dd/mm/aaaa")
    EsperarValueErrorComTrecho(() => ValidarDatasDoMacro("01/02/2026", ""), "andam juntas")
    EsperarValueErrorComTrecho(() => ValidarDatasDoMacro("", "10/02/2026"), "andam juntas")
    EsperarValueErrorComTrecho(() => ValidarDatasDoMacro("01/02/26", "10/02/2026")
        , "A data de entrega deve vir como dd/mm/aaaa")

    FileAppend("OK: remessa_protocolo_regras`n", probe_marcador, "UTF-8")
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
    FileAppend("FAIL: remessa_protocolo_regras`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
