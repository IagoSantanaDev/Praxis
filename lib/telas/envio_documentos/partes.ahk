; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Passos 1 a 14 do roteiro de envio: abrir a tela e deixá-la configurada.
; Todo passo é fatal. A tela não abriu, não confirmou o setor, não aceitou o
; tipo ou não-focusou o campo de conta interrompe a execução, porque a conta
; errada entra no protocolo errado sem sinal na tela.

; No MV a troca de tela acontece no mesmo HWND: o que muda é o título e a
; contagem de controles, não a existência da janela. Por isso a condição de
; chegada é da tela, e o componente traz para frente e estabiliza.
AbrirTelaEnvio(janela) {
    controlesAntes := WinGetControlsHwnd(janela).Length
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Envio: abrindo a tela (Alt+mpe). controles antes=" controlesAntes ".")
    if !EnviarAtalho(janela, ENVIO_ATALHO)
        throw ErroFatal("Não consegui trazer o MOV DOC para frente antes do Alt+mpe.", "AbrirTelaEnvio")
    chegada := () => InStr(WinGetTitle(janela), ENVIO_TITULO)
        && WinGetControlsHwnd(janela).Length != controlesAntes
    hwnd := EsperarTelaPronta(chegada, janela, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    ; Estabilizar prova que a tela parou de mudar, não que ela já aceita o
    ; setor: sem o texto da lista de valores, a escrita cairia numa tela que
    ; ainda não está no estado de consulta.
    if (AguardarImagem(janela, [CaminhoImagemMv("consulta")]
        , Configuracao.TimeoutTelaMs) = 0)
        throw ErroFatal("A tela de envio não mostrou a lista de valores disponível depois de abrir."
            , "AbrirTelaEnvio")
    Registrar(Configuracao.NivelRegistroDetalhe, "Envio: tela pronta em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms. controles depois=" WinGetControlsHwnd(janela).Length ".")
    return hwnd
}

; Setor Atual e Setor de Envio são o mesmo Edit1. A imagem é o que prova que o
; MV aceitou o setor: sem ela, o Enter pode ter sido engolido. O rótulo diz
; qual dos dois setores é este, porque os dois passam pelo mesmo campo.
InformarSetor(janela, setor, imagem, rotulo := "setor") {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Envio: informando o " rotulo " " setor ".")
    if !EscreverTexto(janela, ENVIO_CAMPO_SETOR, setor)
        throw ErroFatal("Não consegui preencher o setor " setor ".", "InformarSetor")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui confirmar o setor " setor " com Enter.", "InformarSetor")
    if (AguardarImagem(janela, [imagem], Configuracao.TimeoutTelaMs) = 0)
        throw ErroFatal("A tela de envio não confirmou o setor " setor ".", "InformarSetor")
    Registrar(Configuracao.NivelRegistroDetalhe, "Envio: " rotulo " confirmado em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

; É checkbox: ControlSetChecked e releitura do estado, não clique.
MarcarCodigoBarras(janela) {
    Registrar(Configuracao.NivelRegistroEtapa, "Envio: marcando Ativar Codigo de Barras.")
    if !MarcarCheckbox(janela, ENVIO_CHECK_CODIGO_BARRAS, true)
        throw ErroFatal("Não consegui marcar Ativar Código de Barras na tela de envio.", "MarcarCodigoBarras")
    Registrar(Configuracao.NivelRegistroDetalhe, "Envio: checkbox de codigo de barras marcado e relido.")
}

; A escolha é por texto e a prova é a leitura de volta, dentro de
; EscolherOpcaoCombo. A letra do roteiro não entra: ela dependeria de o combo
; estar com o foco.
SelecionarTipo(janela, tipo) {
    if !ENVIO_TIPO_ROTULOS.Has(tipo)
        throw ValueError("Tipo de envio desconhecido: " DescreverValorRecusado(tipo), "SelecionarTipo", tipo)
    rotulo := ENVIO_TIPO_ROTULOS[tipo]
    Registrar(Configuracao.NivelRegistroEtapa, "Envio: selecionando o tipo " rotulo ".")
    if !EscolherOpcaoCombo(janela, ENVIO_COMBO_TIPO, rotulo)
        throw ErroFatal("A tela de envio não ficou no tipo " rotulo ". Lido: "
            LerEscolhaCombo(janela, ENVIO_COMBO_TIPO), "SelecionarTipo")
    Registrar(Configuracao.NivelRegistroDetalhe, "Envio: tipo confirmado pela releitura.")
}

; O foco já está no campo de conta desde a configuração. Colar é mais estável
; que digitar número por número no Forms, e a conta entra
; por Shift+Tab só uma vez.
EnviarConta(janela, conta) {
    if !EnviarTexto(janela, conta)
        throw ErroFatal("Não consegui trazer a tela de envio para frente antes de escrever a conta " conta ".", "EnviarConta")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui confirmar a conta " conta " com Enter.", "EnviarConta")
}

; O texto do popup de aviso não é lido: ele não diz o que fazer, só que o
; Enter foi adiantado. Ler por OCR aqui custaria uma chamada por conta sem
; mudar a decisão.
FecharModalEnvio() {
    hwnd := WinExist(MV_MODAL_MENSAGEM)
    if !hwnd
        return true
    if !ClicarBotaoPorTexto("ahk_id " hwnd, MV_MODAL_BOTAO_OK)
        throw ErroFatal("Não consegui clicar no OK do popup do MV.", "FecharModalEnvio")
    return Aguardar(() => !WinExist("ahk_id " hwnd), Configuracao.TimeoutControleMs)
}

; Depois da última conta o MV deixa uma linha em branco; sem excluir, o
; registro nasce com essa linha e o protocolo sai errado.
ExcluirLinhaVazia(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Envio: excluindo a linha vazia.")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, ENVIO_BOTAO_EXCLUIR)
        , [CaminhoImagemMv("consulta")], Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui excluir a linha vazia da tela de envio nem ver a consulta voltar.", "ExcluirLinhaVazia")
    Registrar(Configuracao.NivelRegistroDetalhe, "Envio: linha vazia excluida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

; O retorno à tela de contas é a confirmação visual de que o MV gravou o
; registro; sem essa imagem, o protocolo poderia ser de uma execução anterior.
SalvarEnvio(janela) {
    Registrar(Configuracao.NivelRegistroEtapa, "Envio: salvando o registro.")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, ENVIO_BOTAO_SALVAR)
        , [CaminhoImagemEnvio("campo_conta")], Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui acionar Salvar na tela de envio nem ver o campo de conta voltar.", "SalvarEnvio")
    Registrar(Configuracao.NivelRegistroDetalhe, "Envio salvo.")
}

; O protocolo nasce na grade. Ler por Home, Shift+End e Ctrl+C e a leitura que
; o projeto já usa nas grades, com duas leituras de clipboard e validação.
LerProtocoloGerado(janela) {
    protocolo := LerCampoPorClique(janela, ENVIO_PROTOCOLO_X, ENVIO_PROTOCOLO_Y, ProtocoloEnvioValido)
    if protocolo = ""
        throw ErroFatal("Não consegui ler o protocolo criado pela tela de envio.", "LerProtocoloGerado")
    Registrar(Configuracao.NivelRegistroDetalhe, "Protocolo gerado: " protocolo ".")
    RegistrarFato("protocolo_salvo", Map("protocolo", protocolo))
    return protocolo
}

; Botão que abre o relatório de registro de envio. Quem imprime é o fluxo de
; impressão, que já trata a tela, a instância de fundo e a quantidade de
; cópias; aqui é só o clique.
AcionarImpressaoRegistro(janela) {
    inicio := A_TickCount
    if !ClicarBotao(janela, ENVIO_BOTAO_IMPRIMIR)
        throw ErroFatal("Não consegui acionar a impressão do registro de envio.", "AcionarImpressaoRegistro")
    Registrar(Configuracao.NivelRegistroDetalhe, "Envio: impressao acionada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

; O fluxo fecha a própria tela e devolve o MOV DOC ao estado anterior.
FecharTelaEnvio(janela, assinaturaAntes) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Envio: fechando a tela.")
    FecharTelaDoMv(janela, ENVIO_BOTAO_FECHAR, assinaturaAntes, "Envio", "FecharTelaEnvio")
    Registrar(Configuracao.NivelRegistroDetalhe, "Envio: tela fechada; MOV DOC restaurado em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

; Depois de uma recuperação — baixa de pendência ou correção de setor — o MV
; pode ter deixado outra tela na frente. Voltar para a tela de envio pelo
; título é o que garante que a próxima conta vá para o campo certo.
RetomarTelaEnvio(janela, criterioDeFora := "") {
    return EsperarTelaVoltar(janela, criterioDeFora
        , () => InStr(WinGetTitle(janela), ENVIO_TITULO)
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
}

ReenviarContaAposRecuperacao(janela, conta) {
    RetomarTelaEnvio(janela)
    EnviarConta(janela, conta)
}

; Feito uma vez só, na configuração: depois disso o foco fica no campo de conta
; e cada conta entra com texto e Enter. A imagem chega resolvida porque é o
; fluxo quem sabe qual passo é este.
IrParaCampoConta(janela, imagem) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Envio: levando o foco ao campo de conta.")
    if !EnviarAtalho(janela, "+{Tab}")
        throw ErroFatal("Não consegui levar o foco ao campo de conta.", "IrParaCampoConta")
    if (AguardarImagem(janela, [imagem], Configuracao.TimeoutTelaMs) = 0)
        throw ErroFatal("A tela de envio não mostrou o campo de conta.", "IrParaCampoConta")
    Registrar(Configuracao.NivelRegistroDetalhe, "Envio: campo de conta visivel em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

; Uma conta por vez: o popup é a resposta do MV para aquela conta, e a resposta
; muda o que fazer com ela — reenviar, baixar um documento pendente ou corrigir
; o setor. Nenhum item de resumo sai daqui; o macro é quem agrega.
EnviarContasNaTela(janela, contas, setorAtual, setorEnvio, tipo, eventos) {
    for conta in contas {
        VerificarParada()
        inicioConta := A_TickCount
        EnviarConta(janela, conta)
        concluiu := EnviarContaAteConcluir(janela, conta, setorAtual, setorEnvio, tipo, eventos)
        if concluiu
            Registrar(Configuracao.NivelRegistroDetalhe, "Envio: conta " conta " concluida em "
                ((A_TickCount - inicioConta) & 0xFFFFFFFF) " ms.")
        else
            Registrar(Configuracao.NivelRegistroDetalhe, "Envio: conta " conta " recusada por aviso repetido em "
                ((A_TickCount - inicioConta) & 0xFFFFFFFF) " ms.")
    }
}

; O Enter pode chegar antes da conta: o popup de aviso significa que a conta
; não entrou e ela é reenviada. O segundo aviso da mesma conta vira item e o
; lote segue. O popup de erro é o único que paga OCR.
EnviarContaAteConcluir(janela, conta, setorAtual, setorEnvio, tipo, eventos) {
    tentativas := 0
    avisos := 0
    Loop {
        VerificarParada()
        classificacao := ClassificarModalEnvio(Configuracao.TimeoutModalEnvioMs)
        if classificacao = ""
            return true

        if classificacao = "aviso" {
            FecharModalEnvio()
            EnviarConta(janela, conta)
            avisos += 1
            Registrar(Configuracao.NivelRegistroDetalhe, "Envio: conta " conta " reenviada apos aviso (" avisos ").")
            if AvisoRepetidoRecusaConta(ClassificarModalEnvio(Configuracao.TimeoutModalEnvioMs) = "aviso" ? 2 : 1) {
                RegistrarEvento(eventos, "Envio", "conta_aviso_repetido", Map("conta", conta))
                return false
            }
            continue
        }

        ; Correção sem teto nunca termina: cada volta reenvia a conta e cria
        ; protocolo no MV. Estourando ENVIO_TENTATIVAS_CORRECAO, o macro para
        ; com o nome da conta, em vez de seguir gravando.
        tentativas += 1
        if (tentativas > ENVIO_TENTATIVAS_CORRECAO)
            throw ErroFatal(Format(
                "A conta {1} foi recusada pelo MV {2} vezes seguidas após a correção.",
                conta, tentativas), "EnviarContaAteConcluir")

        leituraPopup := LerMensagemDeErro()
        CorrigirPopupDeErro(janela, conta, leituraPopup, setorAtual, setorEnvio, tipo, eventos)
        ReenviarContaAposRecuperacao(janela, conta)
        continue
    }
}

; O texto do popup de erro decide entre três destinos: documento pendente, que
; exige baixar o protocolo antes de seguir; setor divergente, que se corrige
; reenviando a conta com os setores trocados; e qualquer outra coisa, que é
; modal inesperado e sempre fatal.
CorrigirPopupDeErro(janela, conta, leituraPopup, setorAtual, setorEnvio, tipo, eventos) {
    mensagem := leituraPopup["texto"]
    caminhoPrint := ""
    if (leituraPopup["protocoloPendente"] = "" && leituraPopup["setorRecebido"] = "")
        caminhoPrint := SalvarCapturaDoPopup(MV_MODAL_MENSAGEM, "envio_popup_nao_reconhecido")
    FecharModalEnvio()

    ; O popup do MV responde à última conta enviada; a conta lida por OCR não é
    ; uma confirmação independente.
    protocoloPendente := leituraPopup["protocoloPendente"]
    if protocoloPendente != "" {
        ; Sem coletar contas: aqui a pendência é o que importa, e coletar
        ; custaria uma varredura da grade que o macro não pediu.
        BaixarProtocolo(protocoloPendente, false)
        RegistrarEvento(eventos, "Envio", "documento_pendente_baixado", Map(
            "conta", conta, "protocolo", protocoloPendente))
        return true
    }

    setorRecebido := leituraPopup["setorRecebido"]
    if setorRecebido != "" {
        ; A correção é este mesmo fluxo com uma conta e os setores invertidos:
        ; Setor Atual passa a ser o recebido e Setor de Envio, o configurado.
        ; Como o fluxo exclui a linha vazia, salva e lê o protocolo, a
        ; auto-chamada devolve o protocolo novo e não há caminho de relatório
        ; no meio.
        protocoloNovo := EnviarContasDocumentos([conta], setorRecebido, setorAtual, tipo, false, "")
        BaixarProtocolo(protocoloNovo["resultado"], false)
        for evento in protocoloNovo["eventos"]
            eventos.Push(evento)
        RegistrarEvento(eventos, "Envio", "setor_divergente_corrigido", Map(
            "conta", conta, "protocolo", protocoloNovo["resultado"]))
        return true
    }

    throw ErroFatal(DescreverFalhaPopupNaoReconhecido(conta, mensagem, caminhoPrint), "CorrigirPopupDeErro")
}
