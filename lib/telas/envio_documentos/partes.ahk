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
    return EsperarTelaPronta(chegada, janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
}

; Setor Atual e Setor de Envio são o mesmo Edit1. A imagem é o que prova que o
; MV aceitou o setor: sem ela, o Enter pode ter sido engolido.
InformarSetor(janela, setor, imagem) {
    if !EscreverTexto(janela, ENVIO_CAMPO_SETOR, setor)
        throw ErroFatal("Não consegui preencher o setor " setor ".", "InformarSetor")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui confirmar o setor " setor " com Enter.", "InformarSetor")
    if (AguardarImagem(janela, [imagem], ENVIO_IMG_AREA, Configuracao.TimeoutTela) = 0)
        throw ErroFatal("A tela de envio não confirmou o setor " setor ".", "InformarSetor")
}

; É checkbox: ControlSetChecked e releitura do estado, não clique.
MarcarCodigoBarras(janela) {
    if !MarcarCheckbox(janela, ENVIO_CHECK_CODIGO_BARRAS, true)
        throw ErroFatal("Não consegui marcar Ativar Código de Barras na tela de envio.", "MarcarCodigoBarras")
}

; A escolha é por texto e a prova é a leitura de volta. A letra do roteiro não
; entra: ela dependeria de o combo estar com o foco.
SelecionarTipo(janela, tipo) {
    if !ENVIO_TIPO_ROTULOS.Has(tipo)
        throw ValueError("Tipo de envio desconhecido: " DescreverValorRecusado(tipo), "SelecionarTipo", tipo)
    rotulo := ENVIO_TIPO_ROTULOS[tipo]
    if !EscolherOpcaoCombo(janela, ENVIO_COMBO_TIPO, rotulo)
        throw ErroFatal("A tela de envio recusou a opção " rotulo " no combo de tipo.", "SelecionarTipo")
    if !Aguardar(() => StrCompare(LerEscolhaCombo(janela, ENVIO_COMBO_TIPO), rotulo) = 0
        , Configuracao.TimeoutControle, Configuracao.PollControle)
        throw ErroFatal("A tela de envio não ficou no tipo " rotulo ". Lido: "
            LerEscolhaCombo(janela, ENVIO_COMBO_TIPO), "SelecionarTipo")
}

; O foco já está no campo de conta desde a configuração. Colar é mais estável
; que digitar número por número no Forms (V2, SendContaFast), e a conta entra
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
    hwnd := 0
    if !Aguardar(() => (hwnd := WinExist(MV_MODAL_MENSAGEM)) != 0, timeoutMs)
        return ""

    if !TrazerAFrente("ahk_id " hwnd, Configuracao.TimeoutControle)
        throw ErroFatal("O popup do MV apareceu, mas o Windows recusou o foco. Hwnd: " hwnd, "ClassificarModalEnvio")

    ; O ícone fica no canto do popup e a região não foi medida; procurar na
    ; área Client inteira do modal não depende de medida e não erra por recorte.
    WinGetClientPos(&x, &y, &largura, &altura, "ahk_id " hwnd)
    ; Aviso primeiro, porque os dois ícones convém no mesmo popup e o aviso é
    ; o que não custa OCR.
    indice := AguardarImagem("ahk_id " hwnd
        , [CaminhoImagemMv("modal_aviso"), CaminhoImagemMv("modal_erro")]
        , [x, y, largura, altura], Configuracao.TimeoutControle)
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
    if !ClicarBotao("ahk_id " hwnd, MV_MODAL_BOTAO_OK)
        throw ErroFatal("Não consegui clicar no OK do popup do MV.", "FecharModalEnvio")
    return Aguardar(() => !WinExist("ahk_id " hwnd), Configuracao.TimeoutControle)
}

; Só o popup de erro paga OCR, e uma leitura só: o texto vem da região da
; mensagem, que é o que o Window Spy mediu.
LerMensagemDeErro() {
    hwnd := WinExist(MV_MODAL_MENSAGEM)
    if !hwnd
        throw ErroFatal("O popup de erro do MV não está mais na tela.", "LerMensagemDeErro")
    return LerRegiaoOcr(hwnd, ENVIO_OCR_X, ENVIO_OCR_Y, ENVIO_OCR_LARGURA, ENVIO_OCR_ALTURA)
}

; Depois da última conta o MV deixa uma linha em branco; sem excluir, o
; registro nasce com essa linha e o protocolo sai errado.
ExcluirLinhaVazia(janela) {
    if !ClicarBotao(janela, ENVIO_BOTAO_EXCLUIR)
        throw ErroFatal("Não consegui excluir a linha vazia da tela de envio.", "ExcluirLinhaVazia")
}

; O registro salvo é o que gera o protocolo, e a imagem é a prova de que o MV
; gravou — sem ela, o número lido adiante seria de uma execução anterior.
SalvarEnvio(janela) {
    if !ClicarBotao(janela, ENVIO_BOTAO_SALVAR)
        throw ErroFatal("Não consegui acionar Salvar na tela de envio.", "SalvarEnvio")
    if (AguardarImagem(janela, [CaminhoImagemMv("registro_salvou")], ENVIO_IMG_AREA
        , Configuracao.TimeoutTela) = 0)
        throw ErroFatal("A tela de envio não confirmou o salvamento do registro.", "SalvarEnvio")
}

; O protocolo nasce na grade. Ler por Home, Shift+End e Ctrl+C e a leitura que
; o projeto já usa nas grades, com duas leituras de clipboard e validação.
LerProtocoloGerado(janela) {
    protocolo := LerCampoPorClique(janela, ENVIO_PROTOCOLO_X, ENVIO_PROTOCOLO_Y, ProtocoloEnvioValido)
    if protocolo = ""
        throw ErroFatal("Não consegui ler o protocolo criado pela tela de envio.", "LerProtocoloGerado")
    return protocolo
}

; Botão que abre o relatório de registro de envio. Quem imprime é o fluxo de
; impressão, que já trata a tela, a instância de fundo e a quantidade de
; cópias; aqui é só o clique.
AcionarImpressaoRegistro(janela) {
    if !ClicarBotao(janela, ENVIO_BOTAO_IMPRIMIR)
        throw ErroFatal("Não consegui acionar a impressão do registro de envio.", "AcionarImpressaoRegistro")
}

; O fluxo fecha a própria tela e devolve o MOV DOC ao estado anterior (1.3).
FecharTelaEnvio(janela, assinaturaAntes) {
    if !ClicarBotao(janela, ENVIO_BOTAO_FECHAR)
        throw ErroFatal("Não consegui acionar o fechamento da tela de envio.", "FecharTelaEnvio")
    if !Aguardar(() => !InStr(WinGetTitle(janela), ENVIO_TITULO), Configuracao.TimeoutTela)
        throw ErroFatal("A tela de envio não fechou.", "FecharTelaEnvio")
    if !AguardarAssinatura(janela, assinaturaAntes, Configuracao.TimeoutTela)
        throw ErroFatal("O MOV DOC não voltou ao estado anterior ao envio.", "FecharTelaEnvio")
}

; Depois de uma recuperação — baixa de pendência ou correção de setor — o MV
; pode ter deixado outra tela na frente. Voltar para a tela de envio pelo
; título é o que garante que a próxima conta vá para o campo certo.
RetomarTelaEnvio(janela) {
    return EsperarTelaPronta(() => InStr(WinGetTitle(janela), ENVIO_TITULO)
        , janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
}

; Depois do Enter o MV processa a conta, e cada Enter cria um campo novo — não
; há campo que "esvazie" para observar, nem ClassNN que sirva. O cursor de
; espera é a única prova por conta de que o MV terminou. Quando ele não
; aparece (ponteiro fora da janela), o prazo manda: é o mesmo caminho dos 200 ms
; que já existia, só que agora com um sinal quando o cursor está sobre a tela.
AguardarProcessamentoDaConta(conta, timeoutMs) {
    if !Aguardar(() => A_Cursor = MV_CURSOR_PROCESSANDO, timeoutMs)
        return false

    if !Aguardar(() => A_Cursor != MV_CURSOR_PROCESSANDO, Configuracao.TimeoutTela)
        throw ErroFatal("O MV continuou com o cursor de espera depois da conta " conta ".", "AguardarProcessamentoDaConta")
    return true
}

; Feito uma vez só, na configuração: depois disso o foco fica no campo de conta
; e cada conta entra com texto e Enter. A imagem chega resolvida porque é o
; fluxo quem sabe qual passo é este.
IrParaCampoConta(janela, imagem) {
    if !EnviarAtalho(janela, "+{Tab}")
        throw ErroFatal("Não consegui levar o foco ao campo de conta.", "IrParaCampoConta")
    if (AguardarImagem(janela, [imagem], ENVIO_IMG_AREA, Configuracao.TimeoutTela) = 0)
        throw ErroFatal("A tela de envio não mostrou o campo de conta.", "IrParaCampoConta")
}