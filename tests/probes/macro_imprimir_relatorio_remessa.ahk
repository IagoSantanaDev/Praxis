#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\infra\validacao_catalogo.ahk
#Include ..\..\lib\macros\parametros_manifesto.ahk
#Include ..\..\lib\macros\eventos_impressao.ahk
#Include ..\..\lib\macros\imprimir_relatorio_remessa\manifesto.ahk
#Include ..\..\lib\macros\imprimir_relatorio_remessa\macro.ahk

probe_marcador := A_Temp "\Praxis\macro_imprimir_relatorio_remessa-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
probe_remessas := []
probe_itens := []

try {
    manifesto := ManifestoMacroImprimirRelatorioRemessa()
    ValidarManifestoMacro(manifesto)
    if (manifesto["parametros"].Length != 1
        || manifesto["parametros"][1]["id"] != "remessas"
        || manifesto["parametros"][1]["tipo"] != Configuracao.TipoParametroNumeros
        || !manifesto["parametros"][1]["obrigatorio"])
        throw Error("Manifesto não declarou campo de texto obrigatório para remessas")
    if !ValidarParametrosMacro(manifesto
        , Map("remessas", " , 123456, ,, 654321 , "))
        throw Error("Validação do catálogo rejeitou lista com vazios")

    esperadoDica := "Mínimo " Configuracao.DigitosRemessaMin " dígitos por remessa; separe por vírgula."
    if (manifesto["parametros"][1]["dica"] != esperadoDica)
        throw Error("Dica não explica limite e separador da lista")

    resultado := ExecutarMacroImprimirRelatorioRemessa(
        Map("remessas", " , 123456, ,, 654321 , "))
    if (probe_remessas.Length != 2
        || probe_remessas[1] != "123456"
        || probe_remessas[2] != "654321")
        throw Error("Macro não aparou vazios/espaços ou alterou ordem")
    if (probe_itens.Length != 2
        || probe_itens[1]["nivel"] != Configuracao.NivelItemAviso
        || probe_itens[1]["rotulo"] != "123456"
        || !InStr(probe_itens[1]["mensagem"], "em 12s")
        || probe_itens[2]["nivel"] != Configuracao.NivelItemInformativo
        || probe_itens[2]["rotulo"] != "654321")
        throw Error("Macro não registrou aviso e sucesso por remessa")
    if (resultado["categoria"] != Configuracao.CategoriaOkComAvisos
        || resultado["resumo"] != "Relatórios processados: 2.")
        throw Error("Resultado do macro divergiu da lista processada")

    ConferirListaInvalida("12345", "mínimo")
    ConferirListaInvalida("12345a", "não numérica")
    ConferirListaInvalida("123456, 123456", "duplicada")
    ConferirListaInvalida(" , , `t ", "sem itens")
    if probe_remessas.Length
        throw Error("Lista inválida chegou ao fluxo de tela")

    entradaAusente := false
    try {
        ExecutarMacroImprimirRelatorioRemessa(Map())
    } catch ValueError as erro {
        entradaAusente := erro.What = "ExecutarMacroImprimirRelatorioRemessa"
    }
    if !entradaAusente
        throw Error("Macro aceitou parâmetro ausente")

    FileAppend("OK: macro_imprimir_relatorio_remessa`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: macro_imprimir_relatorio_remessa")
ExitApp()

ConferirListaInvalida(texto, contexto) {
    global probe_remessas
    probe_remessas := []
    recusada := false
    try {
        ExecutarMacroImprimirRelatorioRemessa(Map("remessas", texto))
    } catch ValueError {
        recusada := true
    }
    if !recusada
        throw Error("Lista " contexto " foi aceita")
    if probe_remessas.Length
        throw Error("Lista " contexto " tocou no MV")
}

ConsultarEImprimirRelatorioDaRemessa(remessa) {
    global probe_remessas
    probe_remessas.Push(remessa)
    if (remessa = "123456")
        return Map("confirmada", false, "eventos", [
            Map("tipo", "impressao_andamento_ausente", "timeoutSegundos", 12)
        ])
    return Map("confirmada", true, "eventos", [])
}

RegistrarInicioFluxo(nome, dados) {
}

RegistrarFimFluxo(nome, decorrido, dados) {
}

Registrar(nivel, texto) {
}

AdicionarItem(nivel, rotulo, mensagem) {
    global probe_itens
    probe_itens.Push(Map("nivel", nivel, "rotulo", rotulo, "mensagem", mensagem))
}

CategoriaDoLote() {
    global probe_itens
    for item in probe_itens {
        if (item["nivel"] = Configuracao.NivelItemAviso
            || item["nivel"] = Configuracao.NivelItemExigeAcao)
            return Configuracao.CategoriaOkComAvisos
    }
    return Configuracao.CategoriaOk
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: macro_imprimir_relatorio_remessa`n" detalhe "`n"
        , probe_marcador, "UTF-8")
    ExitApp(1)
}
