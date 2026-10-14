#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\ocr\ocr.ahk
#Include ..\..\lib\telas\envio_documentos\constantes.ahk
#Include ..\..\lib\telas\envio_documentos\auxiliares.ahk
#Include ..\..\lib\telas\envio_documentos\partes.ahk

probe_marcador := A_Temp "\Praxis\envio_partes-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

; Janela sintetica com os controles nas mesmas posicoes de ClassNN da tela real:
; Button1 e o checkbox anterior, Button2 e o Ativar Codigo de Barras, e quatro
; combos anteriores para que o combo de tipo seja ComboBox5 como na tela real.
janelaTeste := Gui("+ToolWindow", "Envio Sintetica")
janelaTeste.AddCheckBox("x10 y10", "")
janelaTeste.AddCheckBox("x10 y40", "")
janelaTeste.AddEdit("x10 y70 w180 h22", "")
for _preenchimento in [1, 2, 3, 4]
    janelaTeste.AddComboBox("x10 y110 w180")
janelaTeste.AddComboBox("x200 y110 w180", ["Ambulatorial", "Hospitalar"])

; As imagens sao resolvidas a partir da raiz do repositorio porque
; Configuracao.PastaAplicacao aponta para a pasta do probe.
raiz := A_ScriptDir "\..\.."
imagemSetor := raiz "\assets\envio_documentos\envio_setor_atual.png"
imagemCampo := raiz "\assets\envio_documentos\envio_campo_conta.png"

falhas := []

try {
    janelaTeste.Show("w240 h180")
    janela := "ahk_id " janelaTeste.Hwnd
    if !IniciarExecucao("envio_partes_probe")
        throw Error("Nao iniciou execucao de probe")

    ; A resolucao de caminho de imagem nao e testavel aqui: Configuracao.PastaAplicacao
    ; aponta para a pasta do probe. Quem prova e o probe de configuracao (caminhos
    ; gerados) e o de imagens (ResolverCaminhoImagem).
    tipoInvalidoCapturado := false
    try CaminhoImagemEnvio("inexistente")
    catch ValueError as erro {
        tipoInvalidoCapturado := true
        if (erro.What != "CaminhoImagemEnvio")
            falhas.Push("Imagem desconhecida nao nomeou a propria funcao")
    }
    if !tipoInvalidoCapturado
        falhas.Push("CaminhoImagemEnvio aceitou tipo inexistente")

    ; Setor: preenche, e falha nomeada porque a imagem nao aparece na janela
    ; sintetica. O campo precisa ter ficado com o texto antes da falha.
    TrazerAFrente(janela, Configuracao.TimeoutControle)
    setorCapturado := false
    try InformarSetor(janela, "356", imagemSetor)
    catch ErroFatal as erro {
        setorCapturado := true
        if (erro.What != "InformarSetor" || !InStr(erro.Message, "não confirmou o setor"))
            falhas.Push("Falha do setor nao foi convertida corretamente: " erro.Message)
    }
    if !setorCapturado
        falhas.Push("InformarSetor aceitou ausencia da imagem do setor")
    if (LerTexto(janela, ENVIO_CAMPO_SETOR) != "356")
        falhas.Push("InformarSetor nao preencheu o campo antes da falha")

    ; Checkbox do codigo de barras.
    if (LerCheckbox(janela, ENVIO_CHECK_CODIGO_BARRAS) != 0)
        falhas.Push("O checkbox de codigo de barras ja nasceu marcado")
    try MarcarCodigoBarras(janela)
    catch ErroFatal as erro {
        falhas.Push("MarcarCodigoBarras falhou (habilitado="
            CheckboxHabilitado(janela, ENVIO_CHECK_CODIGO_BARRAS) "): " erro.Message)
    }
    if (LerCheckbox(janela, ENVIO_CHECK_CODIGO_BARRAS) != 1)
        falhas.Push("MarcarCodigoBarras nao marcou o checkbox")

    ; Tipo: escolhe por texto, confirma por leitura, e recusa tipo fora do mapa.
    SelecionarTipo(janela, "hospitalar")
    if (LerEscolhaCombo(janela, ENVIO_COMBO_TIPO) != "Hospitalar")
        falhas.Push("SelecionarTipo nao deixou o combo em Hospitalar")
    SelecionarTipo(janela, "ambulatorial")
    if (LerEscolhaCombo(janela, ENVIO_COMBO_TIPO) != "Ambulatorial")
        falhas.Push("SelecionarTipo nao trocou o combo para Ambulatorial")
    tipoDesconhecidoCapturado := false
    try SelecionarTipo(janela, "internamento")
    catch ValueError as erro {
        tipoDesconhecidoCapturado := true
    }
    if !tipoDesconhecidoCapturado
        falhas.Push("SelecionarTipo aceitou tipo fora do mapa")

    ; Foco no campo: falha nomeada porque a imagem nao aparece.
    TrazerAFrente(janela, Configuracao.TimeoutControle)
    campoCapturado := false
    try IrParaCampoConta(janela, imagemCampo)
    catch ErroFatal as erro {
        campoCapturado := true
        if (erro.What != "IrParaCampoConta" || !InStr(erro.Message, "campo de conta"))
            falhas.Push("Falha do foco nao foi convertida corretamente: " erro.Message)
    }
    if !campoCapturado
        falhas.Push("IrParaCampoConta aceitou ausencia da imagem do campo")

    ; Abrir: o Alt+mpe nao troca a tela da janela sintetica, entao a falha vem
    ; do componente de espera, com a tela nomeada.
    abrirCapturado := false
    try AbrirTelaEnvio(janela)
    catch ErroFatal as erro {
        abrirCapturado := true
        if (erro.What != "EsperarTelaPronta" || !InStr(erro.Message, "não apareceu"))
            falhas.Push("Falha de abertura nao foi convertida corretamente: " erro.Message)
    }
    if !abrirCapturado
        falhas.Push("AbrirTelaEnvio aceitou tela que nunca apareceu")

    ; ─── Envio e modal ──────────────────────────────────────────────────
    ; Nenhum modal existe no probe, entao a conta e aceita sem reenvio. O ramo de
    ; aviso com reenvio mora no fluxo, onde a recusa vira item de aviso.
    if (ClassificarModalEnvio(200) != "")
        falhas.Push("ClassificarModalEnvio devolveu modal sem existir popup")
    EnviarConta(janela, "13023847")
    if (LerTexto(janela, ENVIO_CAMPO_SETOR) != "356")
        falhas.Push("EnviarConta alterou o campo de setor")

    ; Cursor de espera: nesta maquina o MV nao existe, entao o probe prova so o
    ; caminho sem sinal — o prazo vence e o fluxo segue. A leitura do cursor de
    ; verdade so se prova na rodada no MV.
    if (MV_CURSOR_PROCESSANDO != "AppStarting")
        falhas.Push("Nome do cursor de espera do MV divergiu do aprovado")
    if AguardarProcessamentoDaConta("13023847", 200)
        falhas.Push("AguardarProcessamentoDaConta viu cursor de espera sem MV")

    ; Extratores de texto do popup de erro.
    ; Mensagens medidas na V2 (protocolar.ahk:1607 e 1635).
    pendente := ExtrairProtocoloPendente("Documento pendente de recebimento. Protocolo n. 1234567 devolvido.")
    if (pendente != "1234567")
        falhas.Push("ExtrairProtocoloPendente nao achou 1234567; achou: " pendente)
    if (ExtrairProtocoloPendente("Documento em recebimento no setor 34.") != "")
        falhas.Push("ExtrairProtocoloPendente aceitou mensagem sem protocolo")
    ; Guarda de "pendente": um texto que cita protocolo sem ser de pendencia nao
    ; pode virar protocolo pendente. Texto montado para exercitar a guarda; o
    ; que o MV diz na pratica e o caso medido acima.
    if (ExtrairProtocoloPendente("Conta 13023847 tem protocolo 1234567 com documento recebido em setor diferente.") != "")
        falhas.Push("ExtrairProtocoloPendente aceitou protocolo fora de mensagem de pendencia")
    if (ExtrairProtocoloPendente("Setor no 34 esta diferente do Setor recebido: 356 para conta: 13023847") != "")
        falhas.Push("ExtrairProtocoloPendente confundiu divergencia de setor com pendencia")

    ; OCR trocou "conta" por "canta": e o caso que a normalizacao cobre.
    setor := ExtrairSetorRecebido("Setor no 34 esta diferente do Setor recebido: 356 para canta: 13023847")
    if (setor != "356")
        falhas.Push("ExtrairSetorRecebido nao achou 356; achou: " setor)
    if (ExtrairSetorRecebido("Documento pendente de recebimento. Protocolo n. 1234567") != "")
        falhas.Push("ExtrairSetorRecebido aceitou mensagem de pendencia")
    if (ExtrairSetorRecebido("Conta nao encontrada.") != "")
        falhas.Push("ExtrairSetorRecebido aceitou mensagem sem setor")
    ; Mensagem que cita setor recebido e conta, mas sem "diferente": nao e o
    ; caso de divergencia, e a guarda existe para nao confundir.
    if (ExtrairSetorRecebido("Setor recebido: 356 para conta: 13023847") != "")
        falhas.Push("ExtrairSetorRecebido aceitou mensagem sem 'diferente'")

    ; Normalizacao: acento e "n.0". A troca de "canta" por "conta" ja foi provada
; acima, pelo texto que o OCR devolve.
    normalizado := NormalizarParaCasarOcr("Protocola n.0 recebido. Setor Ação: 356")
    if (normalizado != "protocola n recebido. setor acao: 356")
        falhas.Push("NormalizarParaCasarOcr nao normalizou: " normalizado)

    if (falhas.Length)
        throw Error(JoinTextos(falhas, "`n"))
    FileAppend("OK: envio_partes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao("ociosa")
    janelaTeste.Destroy()
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: envio_partes")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: envio_partes`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}