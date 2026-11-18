#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ajudantes.ahk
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
#Include ..\..\lib\telas\tiss_xml\fluxo.ahk

probe_marcador := A_Temp "\Praxis\tiss_sem_registros-" A_ScriptHwnd ".txt"
probe_log_dir := A_Temp "\Praxis\logs\tiss_sem_registros_probe"
probe_imagem_dir := A_ScriptDir "\ImageSearch"
probe_imagem_sem_registros := probe_imagem_dir "\mv_consulta_sem_registros.png"
probe_imagem_codigo := probe_imagem_dir "\tiss_codigo_convenio.png"
OnError(RegistrarFalhaProbe)
OnExit(LimparImagensProbe)
DirCreate(A_Temp "\Praxis")
DirCreate(probe_imagem_dir)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_consulta_sem_registros.png"
    , probe_imagem_sem_registros, 1)
FileCopy(A_ScriptDir "\..\..\assets\tiss_xml\tiss_codigo_convenio.png"
    , probe_imagem_codigo, 1)

try {
    if !IniciarExecucao("tiss_sem_registros_probe")
        throw Error("Nao iniciou execucao de probe")
    IniciarRegistroNaPasta(A_Temp "\Praxis\logs")

    botaoExecutarAntes := TISS_BOTAO_EXECUTAR
    TISS_BOTAO_EXECUTAR := "Button1"
    telaSemRegistros := Gui("+ToolWindow", "Praxis Probe Consulta TISS Sem Registros")
    telaSemRegistros.AddButton("x10 y10 w120 h25", "Consultar")
    telaSemRegistros.Show("w420 h700")
    janelaSemRegistros := "ahk_id " telaSemRegistros.Hwnd
    WinGetClientPos(,, &_, &alturaSemRegistros, janelaSemRegistros)
    telaSemRegistros.AddPicture("x0 y" (alturaSemRegistros - 20), probe_imagem_sem_registros)
    if !TrazerAFrente(janelaSemRegistros, Configuracao.TimeoutControleMs)
        throw Error("Nao consegui ativar a janela sintetica sem registros")
    if (ConsultarRemessa(janelaSemRegistros) != "sem_registros")
        throw Error("F8 nao reconheceu a imagem sem registros")
    telaSemRegistros.Destroy()

    telaComRegistros := Gui("+ToolWindow", "Praxis Probe Consulta TISS Com Registros")
    telaComRegistros.AddButton("x10 y10 w120 h25", "Consultar")
    telaComRegistros.Show("w420 h700")
    janelaComRegistros := "ahk_id " telaComRegistros.Hwnd
    WinGetClientPos(,, &_, &alturaComRegistros, janelaComRegistros)
    telaComRegistros.AddPicture("x0 y" (alturaComRegistros - 20), probe_imagem_codigo)
    if !TrazerAFrente(janelaComRegistros, Configuracao.TimeoutControleMs)
        throw Error("Nao consegui ativar a janela sintetica com registros")
    if (ConsultarRemessa(janelaComRegistros) != "com_registros")
        throw Error("F8 nao reconheceu a imagem do codigo do convenio")
    telaComRegistros.Destroy()
    TISS_BOTAO_EXECUTAR := botaoExecutarAntes

    botaoFecharAntes := TISS_BOTAO_FECHAR
    TISS_BOTAO_FECHAR := "Button1"
    tela := Gui("+ToolWindow", "Praxis Probe Fechar TISS Sem Registros")
    tela.AddButton("x10 y10 w120 h25", "Sair")
    tela.Show("w420 h300")
    janela := "ahk_id " tela.Hwnd
    if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        throw Error("Nao consegui ativar a janela sintetica")

    RegistrarInicioFluxo("Gerar XML TISS", "remessa=516837")
    resultado := EncerrarXmlTissSemRegistros(janela
        , AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])
        , "516837", A_TickCount)
    if (resultado != "")
        throw Error("Resultado sem registros deveria preservar o contrato de caminho vazio")

    fatos := FatosDoDiario()
    if (fatos.Length != 1 || fatos[1]["tipo"] != "tiss_sem_registros"
        || fatos[1]["remessa"] != "516837")
        throw Error("Fato sem registros nao trouxe a remessa")
    if !InStr(FileRead(CaminhoLogAtual())
        , "TISS: remessa 516837 sem registros; XML não gerado.")
        throw Error("Log nao registrou sem registros sem gerar XML")
    if !WinExist(janela)
        throw Error("A rota de saida fechou a janela sintetica em vez de restaurar a assinatura")

    tela.Destroy()
    TISS_BOTAO_FECHAR := botaoFecharAntes
    EncerrarExecucao(Configuracao.EstadoOciosa)
    FileAppend("OK: tiss_sem_registros`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: tiss_sem_registros")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: tiss_sem_registros`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

LimparImagensProbe(*) {
    global probe_imagem_sem_registros, probe_imagem_codigo, probe_log_dir
    for caminho in [probe_imagem_sem_registros, probe_imagem_codigo] {
        if FileExist(caminho)
            FileDelete(caminho)
    }
    if DirExist(probe_log_dir)
        DirDelete(probe_log_dir, true)
}
