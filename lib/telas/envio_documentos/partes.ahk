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

; Feito uma vez só, na configuração: depois disso o foco fica no campo de conta
; e cada conta entra com texto e Enter. A imagem chega resolvida porque é o
; fluxo quem sabe qual passo é este.
IrParaCampoConta(janela, imagem) {
    if !EnviarAtalho(janela, "+{Tab}")
        throw ErroFatal("Não consegui levar o foco ao campo de conta.", "IrParaCampoConta")
    if (AguardarImagem(janela, [imagem], ENVIO_IMG_AREA, Configuracao.TimeoutTela) = 0)
        throw ErroFatal("A tela de envio não mostrou o campo de conta.", "IrParaCampoConta")
}