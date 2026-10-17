#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\vendor\JSON.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\resultados.ahk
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
#Include ..\..\lib\infra\validacao_catalogo.ahk
#Include ..\..\lib\infra\catalogo.ahk
#Include ..\..\lib\macros\parametros_manifesto.ahk
#Include ..\..\lib\macros\baixa_documentos\macro.ahk
#Include ..\..\lib\macros\baixa_documentos\manifesto.ahk

probe_marcador := A_Temp "\Praxis\macro_baixa_documentos-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    manifesto := ManifestoMacroBaixaDocumentos()
    ValidarManifestoMacro(manifesto)
    ValidarParametrosMacro(manifesto, Map("protocolos", "0012345, 1234567"))
    catalogo := MontarCatalogo([manifesto])
    macroUI := CatalogoParaUI(catalogo)[1]
    if (macroUI["id"] != "baixa_documentos"
        || macroUI["nome"] != "Baixa de documentos"
        || macroUI["categoria"] != "Movimentação"
        || macroUI["parametros"][1]["id"] != "protocolos"
        || macroUI.Has("entrada"))
        throw Error("Manifesto Baixa divergiu do contrato de UI")

    protocolos := ListaDeProtocolos(" 0012345 , 1234567 ")
    if (protocolos.Length != 2 || protocolos[1] != "0012345" || protocolos[2] != "1234567")
        throw Error("Lista valida perdeu ordem, Trim ou zeros a esquerda")
    protocolosComVazios := ListaDeProtocolos(" , 3339222, ,   ")
    if (protocolosComVazios.Length != 1 || protocolosComVazios[1] != "3339222")
        throw Error("Lista nao ignorou itens vazios ou so com espacos")
    if !ValidarParametrosMacro(manifesto, Map("protocolos", "3339222, "))
        throw Error("Validador do catalogo recusou virgula final vazia")

    EsperarValueError(() => ListaDeProtocolos("123456"), "protocolo curto")
    EsperarValueError(() => ListaDeProtocolos("1234567, 1234567"), "protocolo duplicado")
    EsperarValueError(() => ListaDeProtocolos(", , `t`t"), "lista sem protocolo apos ignorar vazios")
    EsperarValueError(() => ListaDeProtocolos("1234A67"), "protocolo nao numerico")
    EsperarValueError(() => ExecutarMacroBaixaDocumentos(Map("protocolos", "123456")), "macro rejeita lista antes do fluxo")

    if !IniciarExecucao("macro_baixa_probe")
        throw Error("Nao iniciou execucao para testar o resultado agregado")
    resultado := FormarResultadoMacroBaixa(2)
    if (resultado["categoria"] != Configuracao.CategoriaOk
        || resultado["resumo"] != "Baixa concluída para 2 protocolo(s).")
        throw Error("Resultado sem avisos divergiu")
    AdicionarItem(Configuracao.NivelItemInformativo, "1234567 | —", "Informativo de teste")
    if (FormarResultadoMacroBaixa(2)["categoria"] != Configuracao.CategoriaOk)
        throw Error("Item informativo deveria manter categoria ok")
    AdicionarItem(Configuracao.NivelItemAviso, "1234567 | —", "Aviso de teste")
    if (FormarResultadoMacroBaixa(2)["categoria"] != Configuracao.CategoriaOkComAvisos)
        throw Error("Aviso deveria elevar categoria para ok_com_avisos")
    EncerrarExecucao(Configuracao.EstadoOciosa)

    FileAppend("OK: macro_baixa_documentos`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao(Configuracao.EstadoOciosa)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: macro_baixa_documentos")
ExitApp()

EsperarValueError(acao, contexto) {
    capturado := false
    try {
        acao.Call()
    } catch ValueError {
        capturado := true
    }
    if !capturado
        throw Error("Era esperado ValueError: " contexto)
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: macro_baixa_documentos`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
