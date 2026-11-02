#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\captura.ahk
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
janelaTeste.AddComboBox("x200 y110 w180", ["A", "H"])
janelaRetomada := Gui("+ToolWindow", ENVIO_TITULO)
janelaRetomada.AddEdit("x10 y10 w180 h22", "")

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

    janelaRetomada.Show("w240 h80")
    inicioRetomada := A_TickCount
    ReenviarContaAposRecuperacao("ahk_id " janelaRetomada.Hwnd, "13283833")
    duracaoRetomada := A_TickCount - inicioRetomada
    if (duracaoRetomada < Configuracao.EstabilidadeTelaMs
        || LerTexto("ahk_id " janelaRetomada.Hwnd, "Edit1") != "13283833")
        throw Error("ReenviarContaAposRecuperacao nao esperou estabilidade e reenviou a conta")
    if (A_Args.Length && A_Args[1] = "--reenvio-only") {
        EncerrarExecucao(Configuracao.EstadoOciosa)
        janelaRetomada.Destroy()
        janelaTeste.Destroy()
        FileAppend("OK: reenvio apos recuperacao`n", probe_marcador, "UTF-8")
        ExitApp(0)
    }

    ; A resolucao de caminho de imagem nao e testavel aqui: Configuracao.PastaAplicacao
    ; aponta para a pasta do probe. Quem prova e o probe de configuracao (caminhos
    ; gerados) e o de imagens (ResolverCaminhoImagem).
    tipoInvalidoCapturado := false
    try CaminhoImagemEnvio("inexistente")
    catch ValueError as erro {
        tipoInvalidoCapturado := true
        if (erro.What != "CaminhoImagemEnvio" || erro.Extra != "inexistente")
            falhas.Push("Imagem desconhecida nao nomeou a propria funcao")
    }
    if !tipoInvalidoCapturado
        falhas.Push("CaminhoImagemEnvio aceitou tipo inexistente")

    ; Setor: preenche, e falha nomeada porque a imagem nao aparece na janela
    ; sintetica. O campo precisa ter ficado com o texto antes da falha.
    TrazerAFrente(janela, Configuracao.TimeoutControleMs)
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
    if (LerEscolhaCombo(janela, ENVIO_COMBO_TIPO) != "H")
        falhas.Push("SelecionarTipo nao deixou o combo em H")
    SelecionarTipo(janela, "ambulatorial")
    if (LerEscolhaCombo(janela, ENVIO_COMBO_TIPO) != "A")
        falhas.Push("SelecionarTipo nao trocou o combo para A")
    tipoDesconhecidoCapturado := false
    try SelecionarTipo(janela, "internamento")
    catch ValueError as erro {
        tipoDesconhecidoCapturado := true
    }
    if !tipoDesconhecidoCapturado
        falhas.Push("SelecionarTipo aceitou tipo fora do mapa")

    ; Foco no campo: falha nomeada porque a imagem nao aparece.
    TrazerAFrente(janela, Configuracao.TimeoutControleMs)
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

    ; Encontrado o modal, a espera de estabilidade nao pode herdar o prazo curto
    ; usado para decidir se houve popup. Sem as imagens de runtime no probe, o
    ; passo deve avancar ate resolver a imagem, depois de estabilizar a janela.
    modalOriginal := MV_MODAL_MENSAGEM
    MV_MODAL_MENSAGEM := "Envio Modal Sintetico"
    janelaModal := Gui("+ToolWindow", "Envio Modal Sintetico")
    janelaModal.Show("w240 h80")
    inicioModal := A_TickCount
    modalEstavel := false
    try ClassificarModalEnvio(200)
    catch ErroFatal as erro {
        modalEstavel := erro.What = "ResolverCaminhoImagem"
        if !modalEstavel
            falhas.Push("Modal sintetico parou antes de estabilizar: " erro.What " " erro.Message)
    } finally {
        MV_MODAL_MENSAGEM := modalOriginal
        janelaModal.Destroy()
    }
    duracaoModal := A_TickCount - inicioModal
    if !modalEstavel
        falhas.Push("ClassificarModalEnvio nao chegou a classificar as imagens do modal sintetico")
    if (duracaoModal < Configuracao.EstabilidadeTelaMs)
        falhas.Push("ClassificarModalEnvio encerrou antes do tempo de estabilidade: " duracaoModal " ms")

    ; O campo de conta da tela real não existia no fixture: a conta entra por
    ; teclado depois que o foco chega nele, e quem faz isso no MV é
    ; IrParaCampoConta, que depende de imagem e não roda aqui. Sem um Edit para
    ; receber, EnviarTexto agora acusa a falta — e antes ele passava, porque não
    ; conferia nada. O campo entra aqui e o foco vai para ele na mão, que é o
    ; contrato que a tela real garante.
    campoConta := janelaTeste.AddEdit("x10 y140 w180 h22", "")
    classeConta := ControlGetClassNN(campoConta.Hwnd)
    if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        falhas.Push("Nao consegui trazer a janela sintetica para frente")
    campoConta.Focus()
    EnviarConta(janela, "13023847")
    if (LerTexto(janela, classeConta) != "13023847")
        falhas.Push("EnviarConta nao escreveu a conta no campo: " LerTexto(janela, classeConta))
    if (LerTexto(janela, ENVIO_CAMPO_SETOR) != "356")
        falhas.Push("EnviarConta alterou o campo de setor")

    ; Extratores de texto do popup de erro.
    ; Mensagens medidas na V2 (protocolar.ahk:1607 e 1635).
    pendente := ExtrairProtocoloPendente("Documento pendente de recebimento. Protocolo n. 1234567 devolvido.")
    if (pendente != "1234567")
        falhas.Push("ExtrairProtocoloPendente nao achou 1234567; achou: " pendente)
    pendenteOcr := ExtrairProtocoloPendente("Atençâad Existe documento pendente de devoluçâo/recebimento. Protocolo n. 3344225")
    if (pendenteOcr != "3344225")
        falhas.Push("ExtrairProtocoloPendente nao extraiu o protocolo OCR 3344225; achou: " pendenteOcr)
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
    setorSemCorrecao := ExtrairSetorRecebido(
        "Setor no 34 esta diferente do Setor recebido: 355 para conta: 13023847")
    if (setorSemCorrecao != "355")
        falhas.Push("ExtrairSetorRecebido alterou o valor reconhecido pelo OCR")
    mensagemSetorOcrReal := "Atençâad O Setor no 34 EEtá diferente do Setor recebida* para conta, 13273872"
    linhaSetorOcrReal := "356 para conta: 13273872"
    if (ExtrairSetorRecebido(mensagemSetorOcrReal) != "")
        falhas.Push("ExtrairSetorRecebido inventou um numero ausente na leitura completa")
    if (ExtrairSetorRecebidoDaLinha(mensagemSetorOcrReal, linhaSetorOcrReal) != "356")
        falhas.Push("ExtrairSetorRecebidoDaLinha nao recuperou 356 no contexto do popup")
    if (ExtrairSetorRecebidoDaLinha("Setor recebido: 356 para conta: 13273872"
        , linhaSetorOcrReal) != "")
        falhas.Push("ExtrairSetorRecebidoDaLinha aceitou mensagem sem divergencia")
    if (ExtrairSetorRecebidoDaLinha(mensagemSetorOcrReal, "13273872 para conta") != "")
        falhas.Push("ExtrairSetorRecebidoDaLinha aceitou numero longo")
    mensagemSetorUm := "Setor no 34 esta diferente do Setor recebido: 355 para conta: 13023847"
    mensagemSetorDois := "Setor no 34 está diferente do setor recebido: 356 para conta: 13023847"
    ; Leitura com o número perdido pelo motor: o texto chega, o digito não.
    mensagemSetorParcial := "Setor no 34 esta diferente do Setor recebido: para conta: 13023847"
    mensagemSetorUm := "Setor no 34 esta diferente do Setor recebido: 355 para conta: 13023847"
    mensagemSetorDois := "Setor no 34 está diferente do setor recebido: 356 para conta: 13023847"
    ; Leitura com o número perdido pelo motor: o texto chega, o digito não.
    mensagemSetorParcial := "Setor no 34 esta diferente do Setor recebido: para conta: 13023847"
    ; Duas voltas iguais de setor devem ser aceitas.
    if (!IsObject(LeituraConfirmadaPopup([mensagemSetorUm, mensagemSetorUm], ["", ""])))
        falhas.Push("Duas leituras iguais de setor nao foram aceitas")
    ; Duas voltas com setores diferentes devem ser fatais.
    if IsObject(LeituraConfirmadaPopup([mensagemSetorUm, mensagemSetorDois], ["", ""]))
        falhas.Push("Duas leituras com setores diferentes foram aceitas")
    ; Volta cujo texto diz 355 e cuja linha diz 356 e' descartada (Q14).
    if IsObject(LeituraConfirmadaPopup([mensagemSetorOcrReal, mensagemSetorOcrReal]
            , ["355 para conta: 13273872", linhaSetorOcrReal]))
        falhas.Push("Volta que contradiz a propria linha foi aceita")
    ; Volta com a linha ausente e volta com 356 para conta: a volta sem numero
    ; nao confirma (Q15).
    if IsObject(LeituraConfirmadaPopup([mensagemSetorOcrReal, mensagemSetorOcrReal]
            , ["", linhaSetorOcrReal]))
        falhas.Push("Volta sem numero confirmou o setor")
    ; Duas voltas com setor recuperado pela complementar devem ser aceitas.
    confirmadaSetor := LeituraConfirmadaPopup([mensagemSetorOcrReal, mensagemSetorOcrReal]
        , [linhaSetorOcrReal, linhaSetorOcrReal])
    if (!IsObject(confirmadaSetor)
        || confirmadaSetor["setorRecebido"] != "356")
        falhas.Push("Duas leituras do setor recuperado nao foram aceitas")
    ; Tres voltas [certa, errada, errada-igual] devem ser fatais.
    if IsObject(LeituraConfirmadaPopup([mensagemSetorOcrReal, mensagemSetorOcrReal, mensagemSetorOcrReal]
            , [linhaSetorOcrReal, "355 para conta: 13273872", "355 para conta: 13273872"]))
        falhas.Push("Tres voltas com duas erradas iguais foram aceitas")
    if IsObject(LeituraConfirmadaPopup(
        [mensagemSetorOcrReal, mensagemSetorOcrReal], ["", ""]))
        falhas.Push("Divergencia de setor foi confirmada sem numero recebido")
    leituraSetorSemNumeroNaPrimeira := LeituraConfirmadaPopup(
        [mensagemSetorOcrReal, mensagemSetorOcrReal, mensagemSetorOcrReal],
        ["", linhaSetorOcrReal, linhaSetorOcrReal])
    if (!IsObject(leituraSetorSemNumeroNaPrimeira)
        || leituraSetorSemNumeroNaPrimeira["setorRecebido"] != "356")
        falhas.Push("LeituraConfirmadaPopup nao aguardou duas leituras do setor recebido")
    leituraSetorRecuperada := LeituraConfirmadaPopup(
        [mensagemSetorOcrReal, mensagemSetorOcrReal, mensagemSetorOcrReal],
        ["355 para conta: 13273872", linhaSetorOcrReal, linhaSetorOcrReal])
    if (!IsObject(leituraSetorRecuperada)
        || leituraSetorRecuperada["texto"] != mensagemSetorOcrReal
        || leituraSetorRecuperada["setorRecebido"] != "356")
        falhas.Push("Terceira leitura nao confirmou o setor recuperado")

    mensagemPendenteUm := "Documento pendente de devolucao. Protocolo n. 3344225"
    mensagemPendenteDois := "Documento pendente de devolucao. Protocolo n. 3344226"
    ; Duas voltas iguais de protocolo devem ser aceitas.
    if (!IsObject(LeituraConfirmadaPopup([mensagemPendenteUm, mensagemPendenteUm], ["", ""])))
        falhas.Push("Duas leituras iguais de protocolo nao foram aceitas")
    ; Duas voltas com protocolos diferentes devem ser fatais.
    if IsObject(LeituraConfirmadaPopup([mensagemPendenteUm, mensagemPendenteDois], ["", ""]))
        falhas.Push("Duas leituras com protocolos diferentes foram aceitas")
    if (ExtrairSetorRecebido("Documento pendente de recebimento. Protocolo n. 1234567") != "")
        falhas.Push("ExtrairSetorRecebido aceitou mensagem de pendencia")
    if (ExtrairSetorRecebido("Conta nao encontrada.") != "")
        falhas.Push("ExtrairSetorRecebido aceitou mensagem sem setor")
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
    janelaRetomada.Destroy()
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

; Dublês: `partes.ahk` reage ao popup do MV chamando o fluxo da Baixa e
; reentrando no envio. Nenhum caminho exercitado por este probe passa por aqui.
BaixarProtocolo(protocolo, coletarContas := true) {
    throw Error("BaixarProtocolo nao exercitado neste probe", "BaixarProtocolo")
}

EnviarContasDocumentos(contas, setorAtual, setorEnvio, tipo, imprimir := false, quantidadeCopias := "", podeFechar := "") {
    throw Error("EnviarContasDocumentos nao exercitado neste probe", "EnviarContasDocumentos")
}
