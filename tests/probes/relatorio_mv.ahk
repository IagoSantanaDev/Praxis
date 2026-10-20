#Requires AutoHotkey v2.0
#SingleInstance Force

; Rodada manual no MV do fluxo de tela do Relatorio Personalizado.
;
; PRE-CONDICAO: o operador abre e autentica o FFCV no MV2000i e deixa o
; FFCV aberto. O modal "Relatorios Personalizado" NAO precisa estar aberto:
; o proprio fluxo abre uma instancia nova e fecha a dele. Se ja houver um
; modal aberto, ele fica intacto (decisao 1.26).
;
; O QUE EDITAR ANTES DE RODAR: o bloco RONDADA_ abaixo. O script grava esses
; valores no relatorio, entao o relatorio diz exatamente o que rodou.
; Esta rodada GRAVA um .csv de verdade em Documentos\Praxis, com o nome que
; voce colocar em RONDADA_ARQUIVO, substituindo o arquivo anterior sem
; perguntar.
;
; O que este script mede, e nao o que ele julga:
;   - o que cada tela do fluxo encontrou (hwnd, PID, classe);
;   - o texto do rotulo lido no Edit1 do modal;
;   - o que o fluxo devolveu (caminho do .csv);
;   - a data e o tamanho do .csv antes e depois;
;   - os itens acumulados pelo dono do estado durante a rodada.
; O veredito do roteiro visual e do usuario: o script nao decide se a tela
; do MV ficou como deveria.
;
; Para interromper uma espera: F3 marca a parada, como na tela do Praxis.
;
; PARA ONDE OLHAR AO TERMINAR:
;   marcador  %TEMP%\Praxis\relatorio_mv-<id>.txt
;   relatorio %TEMP%\Praxis\relatorio_mv-<id>.relatorio.txt
;   arquivo   Documentos\Praxis\<RONDADA_ARQUIVO>.csv

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\diario.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\telas\relatorio_personalizado\constantes.ahk
#Include ..\..\lib\telas\relatorio_personalizado\auxiliares.ahk
#Include ..\..\lib\telas\relatorio_personalizado\partes.ahk
#Include ..\..\lib\telas\relatorio_personalizado\fluxo.ahk

; ── EDITAR ANTES DE RODAR ────────────────────────────────────────────────────
; RONDADA_DOWNS: quantas vezes o fluxo envia {Down}. Depende de onde o
; relatorio pedido esta na lista do modal, na ordem desta estacao.
RONDADA_DOWNS := 121
; RONDADA_ROTULO: o texto que o Edit1 do modal deve mostrar depois dos Downs.
; A copia e literal: o fluxo compara com StrCompare e um espaco a mais aqui
; reprova o fluxo, o que e o comportamento correto.
RONDADA_ROTULO := "RELATÓRIO DE ATENDIMENTOS DAS REMESSAS AMBULATORIAIS"
; RONDADA_TEXTO: o que o fluxo escreve no TEdit1 do EXECUTASQL.EXE.
RONDADA_TEXTO := "519092"
; RONDADA_ARQUIVO: "Envio"
RONDADA_ARQUIVO := "relatorio_teste"
; ────────────────────────────────────────────────────────────────────────────

probe_id := "relatorio_mv"
probe_marcador := A_Temp "\Praxis\" probe_id "-" A_ScriptHwnd ".txt"
probe_relatorio := A_Temp "\Praxis\" probe_id "-" A_ScriptHwnd ".relatorio.txt"
probe_raiz_log := A_Temp "\Praxis\" probe_id "-log-" A_ScriptHwnd

OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

inicio := A_TickCount
linhasRelatorio := []
hwndInicial := 0

F3::MarcarParando()

try {
    ; ── Pre-condicao ────────────────────────────────────────────────────────
    hwndInicial := WinExist(MV_JANELA_FFCV)
    if !hwndInicial
        throw Error("O FFCV nao esta aberto. Abra e autentique o FFCV no MV2000i e rode de novo.")

    caminhoCsv := CaminhoRelatorioCsv(RONDADA_ARQUIVO)

    Anotar("ffcv_hwnd", hwndInicial)
    Anotar("ffcv_pid", WinGetPID(hwndInicial))
    Anotar("ffcv_classe", WinGetClass(hwndInicial))
    Anotar("ffcv_titulo", WinGetTitle(hwndInicial))
    Anotar("modal_presente_antes", WinExist(RELATORIO_JANELA_MODAL) ? "sim (fica intacto)" : "nao")
    Anotar("gerador_presente_antes", WinExist(RELATORIO_JANELA_GERADOR) ? "sim" : "nao")
    Anotar("csv_caminho", caminhoCsv)
    Anotar("csv_presente_antes", FileExist(caminhoCsv) ? "sim" : "nao")
    dataAntes := DataGravacaoCsv(caminhoCsv)
    Anotar("csv_data_antes", dataAntes = "" ? "inexistente" : dataAntes)
    Anotar("csv_bytes_antes", FileExist(caminhoCsv) ? FileGetSize(caminhoCsv) : 0)
    Anotar("rodada_downs", RONDADA_DOWNS)
    Anotar("rodada_rotulo", RONDADA_ROTULO)
    Anotar("rodada_texto", RONDADA_TEXTO)

    ; ── Execucao ────────────────────────────────────────────────────────────
    if !IniciarExecucao(probe_id)
        throw Error("Nao iniciou a execucao para a rodada do relatorio.")
    IniciarRegistroNaPasta(probe_raiz_log)
    Anotar("log_em_arquivo", probe_raiz_log "\" probe_id ".txt")
    Anotar("estado_antes", EstadoAtual())

    t0 := A_TickCount
    caminho := GerarRelatorioPersonalizado(RONDADA_DOWNS, RONDADA_ROTULO, RONDADA_TEXTO, RONDADA_ARQUIVO)
    Anotar("duracao_total_ms", A_TickCount - t0)
    Anotar("retorno_caminho", caminho ? caminho : "(vazio)")

    ; ── Estado depois ───────────────────────────────────────────────────────
    Anotar("ffcv_presente_depois", WinExist(MV_JANELA_FFCV) ? "sim" : "nao")
    Anotar("modal_presente_depois", WinExist(RELATORIO_JANELA_MODAL) ? "sim" : "nao")
    Anotar("gerador_presente_depois", WinExist(RELATORIO_JANELA_GERADOR) ? "sim" : "nao")
    Anotar("csv_presente_depois", FileExist(caminhoCsv) ? "sim" : "nao")
    Anotar("csv_data_depois", DataGravacaoCsv(caminhoCsv) = "" ? "inexistente" : DataGravacaoCsv(caminhoCsv))
    Anotar("csv_bytes_depois", FileExist(caminhoCsv) ? FileGetSize(caminhoCsv) : 0)
    Anotar("csv_gravou_nesta_rodada", GravacaoAtualizada(caminhoCsv, dataAntes) ? "sim" : "NAO")

    itens := ItensAcumulados()
    Anotar("itens_acumulados", itens.Length)
    for item in itens
        Anotar("item", item["nivel"] " | " item["rotulo"] " | " item["mensagem"])

    EncerrarExecucao(Configuracao.EstadoOciosa)
    Anotar("estado_depois", EstadoAtual())

    Anotar("duracao_total_probe_ms", A_TickCount - inicio)
    GravarRelatorio()
    FileAppend("OK: " probe_id "`n", probe_marcador, Configuracao.CodificacaoUtf8)
    MsgBox("OK: " probe_id "`nCsv: " caminho "`nRelatorio: " probe_relatorio, "Praxis - " probe_id, "Iconx")
    ExitApp()
} catch Any as erro {
    Anotar("erro", Descrever(erro))
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao(Configuracao.EstadoErro)
    GravarRelatorio()
    RegistrarFalhaProbe(erro)
}

Anotar(chave, valor) {
    global linhasRelatorio
    linhasRelatorio.Push(chave " = " valor)
}

GravarRelatorio() {
    global probe_relatorio, linhasRelatorio, inicio, hwndInicial
    arquivo := FileOpen(probe_relatorio, "w", Configuracao.CodificacaoUtf8)
    try {
        arquivo.WriteLine("Rodada MV do fluxo de tela do Relatorio Personalizado")
        arquivo.WriteLine("Script: " A_ScriptFullPath)
        arquivo.WriteLine("Quando: " FormatTime(, "dd/MM/yyyy HH:mm:ss"))
        arquivo.WriteLine("")
        arquivo.WriteLine("O script mede o que encontrou. Dizer se a tela do MV ficou")
        arquivo.WriteLine("como deveria e do roteiro visual do usuario.")
        arquivo.WriteLine("Prazo de tela (s): " Configuracao.TimeoutTelaMs / 1000)
        arquivo.WriteLine("Estabilidade exigida (ms): " Configuracao.EstabilidadeTelaMs)
        arquivo.WriteLine("Atalho de navegacao: " RELATORIO_ALTALHO)
        arquivo.WriteLine("")
        arquivo.WriteLine("Situacao inicial do FFCV: " (hwndInicial ? "aberto" : "AUSENTE - pre-condicao nao cumprida"))
        arquivo.WriteLine("")
        for linha in linhasRelatorio
            arquivo.WriteLine(linha)
    } finally {
        arquivo.Close()
    }
}

Descrever(erro) {
    if (erro is Error)
        return erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    if IsObject(erro)
        return Type(erro)
    return "valor nao Error: " erro
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador, probe_id
    DirCreate(A_Temp "\Praxis")
    detalhe := Descrever(erro)
    FileAppend("FAIL: " probe_id "`n" detalhe "`n", probe_marcador, Configuracao.CodificacaoUtf8)
    MsgBox("FAIL: " probe_id "`n" detalhe, "Praxis - " probe_id, "Iconx")
    ExitApp(1)
}