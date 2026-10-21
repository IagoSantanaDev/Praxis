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
    if !EnviarAtalho(janela, ENVIO_ATALHO)
        throw ErroFatal("Não consegui trazer o MOV DOC para frente antes do Alt+mpe.", "AbrirTelaEnvio")
    chegada := () => InStr(WinGetTitle(janela), ENVIO_TITULO)
        && WinGetControlsHwnd(janela).Length != controlesAntes
    return EsperarTelaPronta(chegada, janela, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
}

; Setor Atual e Setor de Envio são o mesmo Edit1. A imagem é o que prova que o
; MV aceitou o setor: sem ela, o Enter pode ter sido engolido.
InformarSetor(janela, setor, imagem) {
    if !EscreverTexto(janela, ENVIO_CAMPO_SETOR, setor)
        throw ErroFatal("Não consegui preencher o setor " setor ".", "InformarSetor")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui confirmar o setor " setor " com Enter.", "InformarSetor")
    if (AguardarImagem(janela, [imagem], MV_AREA_FAIXA_STATUS, Configuracao.TimeoutTelaMs) = 0)
        throw ErroFatal("A tela de envio não confirmou o setor " setor ".", "InformarSetor")
}

; É checkbox: ControlSetChecked e releitura do estado, não clique.
MarcarCodigoBarras(janela) {
    if !MarcarCheckbox(janela, ENVIO_CHECK_CODIGO_BARRAS, true)
        throw ErroFatal("Não consegui marcar Ativar Código de Barras na tela de envio.", "MarcarCodigoBarras")
}

; A escolha é por texto e a prova é a leitura de volta, dentro de
; EscolherOpcaoCombo. A letra do roteiro não entra: ela dependeria de o combo
; estar com o foco.
SelecionarTipo(janela, tipo) {
    if !ENVIO_TIPO_ROTULOS.Has(tipo)
        throw ValueError("Tipo de envio desconhecido: " DescreverValorRecusado(tipo), "SelecionarTipo", tipo)
    rotulo := ENVIO_TIPO_ROTULOS[tipo]
    if !EscolherOpcaoCombo(janela, ENVIO_COMBO_TIPO, rotulo)
        throw ErroFatal("A tela de envio não ficou no tipo " rotulo ". Lido: "
            LerEscolhaCombo(janela, ENVIO_COMBO_TIPO), "SelecionarTipo")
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

; Nenhum modal no prazo é o caso normal: a conta entrou. Modal que aparece é
; classificado pelo ícone, não pelo texto — a janela chega primeiro e o ícone
; diz o que é, para só o aviso de erro pagar OCR.
; Devolve "aviso", "erro" ou "" (conta aceita).
ClassificarModalEnvio(timeoutMs) {
    if !Aguardar(() => WinExist(MV_MODAL_MENSAGEM) != 0, timeoutMs)
        return ""

    ; A chegada já foi conferida acima, e o componente compartilhado confirma
    ; de novo, foca e estabiliza: é o mesmo das outras telas e nomeia as quatro
    ; causas, por isso a tela não escreve o próprio "recusou o foco". Se o
    ; popup sumir nesse intervalo, o componente diz que ele sumiu.
    ; `timeoutMs` só limita a detecção rápida de popup; depois que apareceu,
    ; a tela precisa do prazo completo para estabilizar.
    hwnd := EsperarTelaPronta(() => true, MV_MODAL_MENSAGEM
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)

    ; ImageSearch usa coordenadas Client; a posição de janela devolvida por
    ; WinGetClientPos é de tela, então a área inteira vem de AreaCliente.
    janela := "ahk_id " hwnd
    area := AreaCliente(janela)
    ; Aviso primeiro, porque os dois ícones convém no mesmo popup e o aviso é
    ; o que não custa OCR.
    indice := AguardarImagem(janela
        , [CaminhoImagemMv("modal_aviso"), CaminhoImagemMv("modal_erro")]
        , area, Configuracao.TimeoutControleMs)
    if (indice = 1)
        return "aviso"
    if (indice = 2)
        return "erro"
    throw ErroFatal("O popup do MV apareceu sem nenhum dos ícones de aviso ou erro. Hwnd: " hwnd, "ClassificarModalEnvio")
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

; Só o popup de erro paga OCR. A segunda linha complementa uma divergência de
; setor sem número ou uma pendência sem protocolo, sempre ancorada no texto
; completo do popup.
LerMensagemDeErro() {
    inicio := A_TickCount
    hwnd := WinExist(MV_MODAL_MENSAGEM)
    if !hwnd
        throw ErroFatal("O popup de erro do MV não está mais na tela.", "LerMensagemDeErro")

    Registrar(Configuracao.NivelRegistroEtapa, "Envio: iniciando leitura OCR do popup de erro. hwnd=" hwnd ".")
    leituras := []
    linhasComplementares := []
    Loop ENVIO_OCR_LEITURAS {
        if (A_Index > 1) {
            Sleep(ENVIO_OCR_INTERVALO_CONFIRMACAO_MS)
            if !WinExist("ahk_id " hwnd)
                throw ErroFatal("O popup de erro do MV saiu durante a leitura.", "LerMensagemDeErro")
        }
        escala := A_Index = 1 ? ENVIO_OCR_ESCALA : ENVIO_OCR_ESCALA_CONFERENCIA
        leituraInicio := A_TickCount
        mensagem := Trim(LerRegiaoOcr(hwnd, ENVIO_OCR_X, ENVIO_OCR_Y
            , ENVIO_OCR_LARGURA, ENVIO_OCR_ALTURA, escala).Text)
        Registrar(Configuracao.NivelRegistroDetalhe, "Envio: OCR bruto leitura " A_Index
            " escala=" escala " tempo=" ((A_TickCount - leituraInicio) & 0xFFFFFFFF) "ms texto=" mensagem ".")
        linhaComplementar := ""
        precisaSetor := MensagemIndicaDivergenciaSetor(mensagem)
            && ExtrairSetorRecebido(mensagem) = ""
        precisaProtocolo := MensagemIndicaDocumentoPendente(mensagem)
            && ProtocoloPendenteNaLeitura(mensagem) = ""
        if (precisaSetor || precisaProtocolo) {
            complementarInicio := A_TickCount
            linhaComplementar := Trim(LerRegiaoOcr(hwnd
                , ENVIO_OCR_COMPLEMENTAR_X, ENVIO_OCR_COMPLEMENTAR_Y
                , ENVIO_OCR_COMPLEMENTAR_LARGURA, ENVIO_OCR_COMPLEMENTAR_ALTURA
                , ENVIO_OCR_ESCALA_COMPLEMENTAR
                , ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO).Text)
            Registrar(Configuracao.NivelRegistroDetalhe, "Envio: OCR bruto complementar leitura " A_Index
                " tempo=" ((A_TickCount - complementarInicio) & 0xFFFFFFFF) "ms texto=" linhaComplementar ".")
        }
        leituras.Push(mensagem)
        linhasComplementares.Push(linhaComplementar)

        confirmado := LeituraConfirmadaPopup(leituras, linhasComplementares)
        if IsObject(confirmado) {
            Registrar(Configuracao.NivelRegistroDetalhe, "Envio: leitura OCR do popup confirmada em "
                ((A_TickCount - inicio) & 0xFFFFFFFF) "ms.")
            return confirmado
        }
    }

    throw ErroFatal("Leituras OCR do popup divergiram. "
        . JoinTextos(leituras, " | ")
        . " | Linhas complementares: " JoinTextos(linhasComplementares, " | "),
        "LerMensagemDeErro")
}

; Depois da última conta o MV deixa uma linha em branco; sem excluir, o
; registro nasce com essa linha e o protocolo sai errado.
ExcluirLinhaVazia(janela) {
    if !ClicarEConferir(janela, () => ClicarBotao(janela, ENVIO_BOTAO_EXCLUIR)
        , [CaminhoImagemMv("consulta")], MV_AREA_FAIXA_STATUS, Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui excluir a linha vazia da tela de envio nem ver a consulta voltar.", "ExcluirLinhaVazia")
}

; O retorno à tela de contas é a confirmação visual de que o MV gravou o
; registro; sem essa imagem, o protocolo poderia ser de uma execução anterior.
SalvarEnvio(janela) {
    if !ClicarEConferir(janela, () => ClicarBotao(janela, ENVIO_BOTAO_SALVAR)
        , [CaminhoImagemEnvio("campo_conta")], MV_AREA_FAIXA_STATUS, Configuracao.TimeoutTelaMs)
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
    if !ClicarBotao(janela, ENVIO_BOTAO_IMPRIMIR)
        throw ErroFatal("Não consegui acionar a impressão do registro de envio.", "AcionarImpressaoRegistro")
}

; O fluxo fecha a própria tela e devolve o MOV DOC ao estado anterior.
FecharTelaEnvio(janela, assinaturaAntes) {
    FecharTelaDoMv(janela, ENVIO_BOTAO_FECHAR, assinaturaAntes, "Envio", "FecharTelaEnvio")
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
    if !EnviarAtalho(janela, "+{Tab}")
        throw ErroFatal("Não consegui levar o foco ao campo de conta.", "IrParaCampoConta")
    if (AguardarImagem(janela, [imagem], MV_AREA_FAIXA_STATUS, Configuracao.TimeoutTelaMs) = 0)
        throw ErroFatal("A tela de envio não mostrou o campo de conta.", "IrParaCampoConta")
}