#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\resultados.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\tiss_xml\constantes.ahk
#Include ..\..\lib\telas\tiss_xml\auxiliares.ahk
#Include ..\..\lib\telas\tiss_xml\partes.ahk

probe_marcador := A_Temp "\Praxis\tiss_cancelar_xml-" A_ScriptHwnd ".txt"
probe_imagem_dir := A_ScriptDir "\ImageSearch"
probe_imagem_info := probe_imagem_dir "\mv_modal_info.png"
probe_imagem_aviso := probe_imagem_dir "\mv_modal_aviso.png"
probe_imagem_erro := probe_imagem_dir "\mv_modal_erro.png"
probe_imagem_codigo_cliente := probe_imagem_dir "\tiss_codigo_cliente.png"
probe_tela := 0
probe_popup := 0
probe_titulo_popup := TISS_MODAL_CANCELAR_TITULO
probe_editar4 := 0
probe_modo_popup := ""
probe_cliques := []
probe_competencia := "11/2026"
probe_caso := ""
probe_janela_popup := "Mensagem ao Usuário do MV 2000 ahk_class AutoHotkeyGUI"
MV_MODAL_MENSAGEM := probe_janela_popup
TISS_MODAL_CANCELAR_SELETOR_GENERICO := TISS_MODAL_CANCELAR_TITULO_GENERICO " ahk_class AutoHotkeyGUI"
OnError(RegistrarFalhaProbe)
OnExit(LimparProbe)
DirCreate(A_Temp "\Praxis")
DirCreate(probe_imagem_dir)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_modal_info.png", probe_imagem_info, 1)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_modal_aviso.png", probe_imagem_aviso, 1)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_modal_erro.png", probe_imagem_erro, 1)
FileCopy(A_ScriptDir "\..\..\assets\tiss_xml\tiss_codigo_cliente.png", probe_imagem_codigo_cliente, 1)

try {
    if !IniciarExecucao("tiss_cancelar_xml_probe")
        throw Error("Nao iniciou execucao de probe")

    CriarTelaProbe("nenhum")
    resultado := ConsultarEResolverCancelamentoTiss(probe_tela.Hwnd
        , "516837", "sem_registros")
    ExigirResultadoProbe(resultado, "516837", "", "", "sem_registros", "sem_registros")
    fatos := FatosDoDiario()
    if (fatos.Length != 1 || fatos[1]["tipo"] != "tiss_sem_registros"
        || fatos[1]["remessa"] != "516837")
        throw Error("Consulta sem registros nao preservou o fato com a remessa")
    if !WinExist("ahk_id " probe_tela.Hwnd)
        throw Error("O helper fechou a tela TISS no ramo sem registros")
    probe_tela.Destroy()

    probe_cliques := []
    CriarTelaProbe("nenhum")
    AgendarCompetenciaAposDuasTabs()
    resultado := ConsultarEResolverCancelamentoTiss(probe_tela.Hwnd
        , "516838", "com_registros", false)
    ExigirResultadoProbe(resultado, "516838", "930", probe_competencia
        , "com_registros", "nao_solicitado")
    if (ControlGetClassNN(ControlGetFocus("ahk_id " probe_tela.Hwnd)) != "Edit6")
        throw Error("O helper nao enviou exatamente duas Tabs a partir de Edit4")
    if (probe_cliques.Length != 0)
        throw Error("cancelarXml=false acionou um botao")
    probe_tela.Destroy()

    probe_cliques := []
    CriarTelaProbe("info")
    AgendarCompetenciaAposDuasTabs()
    resultado := ConsultarEResolverCancelamentoTiss(probe_tela.Hwnd
        , "516839", "com_registros")
    ExigirResultadoProbe(resultado, "516839", "930", probe_competencia
        , "com_registros", "cancelado")
    if (probe_cliques.Length != 1 || probe_cliques[1] != "sim")
        throw Error("O popup info nao confirmou Sim exatamente uma vez")
    probe_tela.Destroy()

    probe_cliques := []
    probe_titulo_popup := TISS_MODAL_CANCELAR_TITULO_GENERICO
    CriarTelaProbe("info")
    AgendarCompetenciaAposDuasTabs()
    resultado := ConsultarEResolverCancelamentoTiss(probe_tela.Hwnd
        , "516843", "com_registros")
    ExigirResultadoProbe(resultado, "516843", "930", probe_competencia
        , "com_registros", "cancelado")
    if (probe_cliques.Length != 1 || probe_cliques[1] != "sim")
        throw Error("O titulo generico com icone e controle esperados nao foi aceito")
    probe_tela.Destroy()
    probe_titulo_popup := TISS_MODAL_CANCELAR_TITULO

    probe_cliques := []
    probe_titulo_popup := TISS_MODAL_CANCELAR_TITULO_SEM_ESPACO
    CriarTelaProbe("info")
    AgendarCompetenciaAposDuasTabs()
    resultado := ConsultarEResolverCancelamentoTiss(probe_tela.Hwnd
        , "516844", "com_registros")
    ExigirResultadoProbe(resultado, "516844", "930", probe_competencia
        , "com_registros", "cancelado")
    if (probe_cliques.Length != 1 || probe_cliques[1] != "sim")
        throw Error("O titulo confirmado sem espaco nao foi aceito")
    probe_tela.Destroy()
    probe_titulo_popup := TISS_MODAL_CANCELAR_TITULO

    probe_cliques := []
    CriarTelaProbe("aviso")
    AgendarCompetenciaAposDuasTabs()
    resultado := ConsultarEResolverCancelamentoTiss(probe_tela.Hwnd
        , "516840", "com_registros")
    ExigirResultadoProbe(resultado, "516840", "930", probe_competencia
        , "com_registros", "sem_xml")
    if (probe_cliques.Length != 2 || probe_cliques[1] != "nao"
        || probe_cliques[2] != "seguinte")
        throw Error("O aviso nao respondeu Nao e depois Button1 do popup info")
    probe_tela.Destroy()

    probe_cliques := []
    CriarTelaProbe("info")
    probe_editar4.Value := ""
    AgendarCompetenciaAposDuasTabs()
    resultado := ConsultarEResolverCancelamentoTiss(probe_tela.Hwnd
        , "516842", "com_registros")
    ExigirResultadoProbe(resultado, "516842", "", probe_competencia
        , "com_registros", "cancelado")
    if (probe_cliques.Length != 1 || probe_cliques[1] != "sim")
        throw Error("Campo Edit4 vazio impediu o cancelamento solicitado")
    probe_tela.Destroy()

    AbrirPopupProbe("erro")
    popup := "ahk_id " probe_popup.Hwnd
    if !TrazerAFrente(popup, Configuracao.TimeoutControleMs)
        throw Error("Nao ativou o popup sintetico com icone de erro")
    if (ClassificarIconeModalMv(popup, ["erro"], Configuracao.TimeoutControleMs) != "erro")
        throw Error("ClassificarIconeModalMv nao identificou o icone de erro")
    probe_popup.Destroy()

    probe_cliques := []
    probe_caso := "controle desconhecido"
    probe_titulo_popup := TISS_MODAL_CANCELAR_TITULO_GENERICO
    CriarTelaProbe("info_controle_desconhecido")
    AgendarCompetenciaAposDuasTabs()
    EsperarErroFatal(() => ConsultarEResolverCancelamentoTiss(probe_tela.Hwnd
        , "516841", "com_registros"), "CancelarXmlTiss")
    if (probe_cliques.Length != 0 || !WinExist("ahk_id " probe_popup.Hwnd))
        throw Error("Popup com controle desconhecido foi clicado ou fechado")
    probe_popup.Destroy()
    probe_tela.Destroy()
    probe_titulo_popup := TISS_MODAL_CANCELAR_TITULO

    probe_cliques := []
    probe_caso := "icone desconhecido"
    probe_titulo_popup := TISS_MODAL_CANCELAR_TITULO_GENERICO
    AbrirPopupProbe("desconhecido")
    popup := "ahk_id " probe_popup.Hwnd
    EsperarErroFatal(() => ClassificarPopupCancelamentoTiss(popup, 0)
        , "ClassificarPopupCancelamentoTiss")
    if (probe_cliques.Length != 0 || !WinExist(popup))
        throw Error("Popup com icone desconhecido foi alterado")
    probe_caso := "titulo desconhecido"
    probe_popup.Destroy()
    probe_titulo_popup := "Mensagem ao Usuário diferente"
    AbrirPopupProbe("info")
    popup := "ahk_id " probe_popup.Hwnd
    EsperarErroFatal(() => ClassificarPopupCancelamentoTiss(popup)
        , "ClassificarPopupCancelamentoTiss")
    probe_titulo_popup := TISS_MODAL_CANCELAR_TITULO
    MV_MODAL_MENSAGEM := probe_janela_popup
    probe_popup.Destroy()

    EncerrarExecucao(Configuracao.EstadoOciosa)
    FileAppend("OK: tiss_cancelar_xml`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: tiss_cancelar_xml")
ExitApp()

CriarTelaProbe(modoPopup) {
    global probe_tela, probe_modo_popup, probe_editar4, probe_imagem_codigo_cliente
    probe_modo_popup := modoPopup
    probe_tela := Gui("+ToolWindow", "Praxis Probe TISS Cancelamento")
    probe_tela.AddButton("x10 y10 w100 h25", "Consultar")
    probe_tela.AddButton("x120 y10 w100 h25", "Outro")
    probe_tela.AddButton("x230 y10 w150 h25", TISS_ROTULO_CANCELAR_XML)
        .OnEvent("Click", AbrirModalCancelamentoProbe)
    Loop 6 {
        controle := probe_tela.AddEdit("x10 y" (45 + A_Index * 30) " w180 h24")
        if (A_Index = 4) {
            controle.Value := "930"
            probe_editar4 := controle
        } else if (A_Index = 6) {
            controle.Value := "depois"
        }
    }
    probe_tela.Show("w430 h280")
    janela := "ahk_id " probe_tela.Hwnd
    if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        throw Error("Nao ativou a tela TISS sintetica")
    ControlFocus("Edit4", janela)
}

AgendarCompetenciaAposDuasTabs() {
    SetTimer(AtualizarCompetenciaNoEdit4, 10)
}

AtualizarCompetenciaNoEdit4() {
    global probe_tela, probe_editar4, probe_competencia, probe_imagem_codigo_cliente
    if !IsObject(probe_tela) || !WinExist("ahk_id " probe_tela.Hwnd) {
        SetTimer(AtualizarCompetenciaNoEdit4, 0)
        return
    }
    try foco := ControlGetFocus("ahk_id " probe_tela.Hwnd)
    catch TargetError
        return
    if (ControlGetClassNN(foco) = "Edit6") {
        probe_tela.AddPicture("x220 y70", probe_imagem_codigo_cliente)
        probe_editar4.Value := probe_competencia
        SetTimer(AtualizarCompetenciaNoEdit4, 0)
    }
}

AbrirModalCancelamentoProbe(*) {
    global probe_modo_popup
    switch probe_modo_popup {
        case "info":
            AbrirPopupProbe("info", false, "&SIM")
        case "aviso":
            AbrirPopupProbe("aviso")
        case "erro":
            AbrirPopupProbe("erro")
        case "info_controle_desconhecido":
            AbrirPopupProbe("info", false, "&Continuar")
    }
}

AbrirPopupProbe(tipo, seguinte := false, rotuloSim := "&Sim") {
    global probe_popup, probe_imagem_info, probe_imagem_aviso, probe_imagem_erro
    global probe_titulo_popup
    titulo := probe_titulo_popup
    probe_popup := Gui("+ToolWindow", titulo)
    if (tipo = "desconhecido")
        probe_popup.AddText("x10 y10 w120 h25", "Icone nao reconhecido")
    else {
        imagem := tipo = "info" ? probe_imagem_info
            : tipo = "aviso" ? probe_imagem_aviso : probe_imagem_erro
        probe_popup.AddPicture("x10 y10", imagem)
    }
    if seguinte {
        probe_popup.AddButton("x10 y70 w100 h25", "&OK")
            .OnEvent("Click", FecharPopupSeguinteProbe)
        probe_popup.AddButton("x120 y70 w100 h25", "&Não")
            .OnEvent("Click", RegistrarCliqueInesperadoProbe)
    } else {
        rotuloNao := probe_popup.AddButton("x10 y70 w100 h25", "&Não")
        rotuloSimControl := probe_popup.AddButton("x120 y70 w100 h25", rotuloSim)
        if (tipo = "aviso")
            rotuloNao.OnEvent("Click", ResponderAvisoProbe)
        else
            rotuloNao.OnEvent("Click", RegistrarCliqueInesperadoProbe)
        if (StrCompare(StrReplace(rotuloSim, "&"), "Sim", false) = 0)
            rotuloSimControl.OnEvent("Click", FecharPopupInfoProbe)
        else
            rotuloSimControl.OnEvent("Click", RegistrarCliqueInesperadoProbe)
    }
    probe_popup.Show("w280 h130")
}

ResponderAvisoProbe(*) {
    global probe_popup, probe_cliques
    probe_cliques.Push("nao")
    probe_popup.Destroy()
    AbrirPopupProbe("info", true)
}

FecharPopupInfoProbe(*) {
    global probe_popup, probe_cliques
    probe_cliques.Push("sim")
    probe_popup.Destroy()
}

FecharPopupSeguinteProbe(*) {
    global probe_popup, probe_cliques
    probe_cliques.Push("seguinte")
    probe_popup.Destroy()
}

RegistrarCliqueInesperadoProbe(*) {
    global probe_cliques
    probe_cliques.Push("inesperado")
}

ExigirResultadoProbe(resultado, remessa, convenio, competencia, estado, cancelamento) {
    global probe_tela, probe_editar4
    if (resultado["remessa"] != remessa || resultado["convenio"] != convenio
        || resultado["competencia"] != competencia
        || resultado["estado_consulta"] != estado
        || resultado["cancelamento"] != cancelamento)
        throw Error("Resultado TISS inesperado: remessa=" resultado["remessa"]
            " convenio=" resultado["convenio"] " competencia=" resultado["competencia"]
            " estado=" resultado["estado_consulta"]
            " cancelamento=" resultado["cancelamento"]
            " foco=" ControlGetClassNN(ControlGetFocus("ahk_id " probe_tela.Hwnd))
            " campo=" probe_editar4.Value)
}

EsperarErroFatal(funcao, whatEsperado) {
    global probe_caso
    ocorreu := false
    try funcao()
    catch ErroFatal as erro {
        ocorreu := true
        if (erro.What != whatEsperado)
            throw Error("ErroFatal inesperado: " erro.What " / " erro.Message)
    }
    if !ocorreu
        throw Error("A situacao insegura foi aceita (" probe_caso "): " whatEsperado)
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: tiss_cancelar_xml`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

LimparProbe(*) {
    global probe_popup, probe_tela
    global probe_imagem_info, probe_imagem_aviso, probe_imagem_erro, probe_imagem_codigo_cliente
    SetTimer(AtualizarCompetenciaNoEdit4, 0)
    if IsObject(probe_popup) {
        try probe_popup.Destroy()
        catch
        {
        }
    }
    if IsObject(probe_tela) {
        try probe_tela.Destroy()
        catch
        {
        }
    }
    for caminho in [probe_imagem_info, probe_imagem_aviso, probe_imagem_erro, probe_imagem_codigo_cliente]
        if FileExist(caminho)
            FileDelete(caminho)
}
