; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Fluxo de tela da Protocolação de Envio de Documentos. Ele envia as contas do
; macro, fecha o registro e devolve o número do protocolo gerado — e só isso.
; Quem separa contas por remessa, quem escolhe o tipo e quem decide imprimir é
; o macro, porque tudo isso muda por execução.
;
; Duas exceções conhecidas à regra de que fluxo de tela não chama outro fluxo:
; a pendência chama BaixarProtocolo e a impressão chama ImprimirRelatorioEnvio.
; As duas são a reação do próprio MV ao que esta tela fez, e as duas telas
; existem. A correção de setor não é uma terceira: ela chama este mesmo fluxo.

EnviarContasDocumentos(contas, setorAtual, setorEnvio, tipo, imprimir := false, quantidadeCopias := "") {
    inicio := A_TickCount
    RegistrarInicioFluxo("Envio de Documentos", "contas=" contas.Length ", tipo=" tipo ", imprimir=" (imprimir ? "sim" : "nao") ", copias=" (quantidadeCopias = "" ? "<vazio>" : quantidadeCopias))
    ValidarEnvioDocumentos(contas, setorAtual, setorEnvio, tipo)

    clipboardSalvo := ClipboardAll()
    eventos := []
    try {
        janela := GarantirModulo(MV_JANELA_MOVDOC, "MOV DOC"
            , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
        assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])

        AbrirTelaEnvio(janela)
        InformarSetor(janela, setorAtual, CaminhoImagemEnvio("setor_atual"))
        InformarSetor(janela, setorEnvio, CaminhoImagemEnvio("setor_envio"))
        MarcarCodigoBarras(janela)
        SelecionarTipo(janela, tipo)
        IrParaCampoConta(janela, CaminhoImagemEnvio("campo_conta"))

        EnviarContasNaTela(janela, contas, setorAtual, setorEnvio, tipo, eventos)

        ExcluirLinhaVazia(janela)
        SalvarEnvio(janela)
        protocolo := LerProtocoloGerado(janela)

        if imprimir {
            AcionarImpressaoRegistro(janela)
            ; Confirmação da impressão e o que aconteceu sem confirmação são do
            ; fluxo de impressão, que já trata tela, instância de fundo e
            ; cópias. O evento sobe para quem chamou e vira item no macro.
            impressao := ImprimirRelatorioEnvio(quantidadeCopias)
            for evento in impressao["eventos"]
                eventos.Push(evento)
            RetomarTelaEnvio(janela)
        }

        FecharTelaEnvio(janela, assinaturaAntes)
        Registrar(Configuracao.NivelRegistroDetalhe, "Envio: protocolo gerado " protocolo " em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
        RegistrarFimFluxo("Envio de Documentos", ((A_TickCount - inicio) & 0xFFFFFFFF), "protocolo=" protocolo)
        return Map("resultado", protocolo, "eventos", eventos)
    } finally {
        ; Restaurar o clipboard nao deve mascarar o erro original (inclusive
        ; ParadaSolicitada): se o Windows/rdpclip segurar o clipboard, registrar
        ; a falha e seguir, sem propagar.
        try {
            A_Clipboard := clipboardSalvo
        } catch as erroClipboard {
            Registrar(Configuracao.NivelRegistroDetalhe, "Envio: falha ao restaurar o clipboard: " erroClipboard.Message ".")
        }
    }
}

; Entrada inválida é recusada antes de o MV ser tocado: uma conta com letra
; viraria protocolo errado sem sinal na tela.
ValidarEnvioDocumentos(contas, setorAtual, setorEnvio, tipo) {
    if !(contas is Array) || contas.Length = 0
        throw ValueError("A lista de contas do envio precisa ter ao menos uma conta (recebido: "
            DescreverValorRecusado(contas) ")", "ValidarEnvioDocumentos", contas)
    for conta in contas {
        if !ContaEnvioValida(conta)
            throw ValueError("Conta inválida para envio (recebido: "
                DescreverValorRecusado(conta) ")", "ValidarEnvioDocumentos", conta)
    }
    if !(setorAtual is String) || !RegExMatch(setorAtual, "^\d+$")
        throw ValueError("Setor atual inválido (recebido: "
            DescreverValorRecusado(setorAtual) ")", "ValidarEnvioDocumentos", setorAtual)
    if !(setorEnvio is String) || !RegExMatch(setorEnvio, "^\d+$")
        throw ValueError("Setor de envio inválido (recebido: "
            DescreverValorRecusado(setorEnvio) ")", "ValidarEnvioDocumentos", setorEnvio)
    if !(tipo is String) || !ENVIO_TIPO_ROTULOS.Has(tipo)
        throw ValueError("Tipo de envio inválido (recebido: "
            DescreverValorRecusado(tipo) ")", "ValidarEnvioDocumentos", tipo)
    return true
}

; Uma conta por vez: o popup é a resposta do MV para aquela conta, e a resposta
; muda o que fazer com ela — reenviar, baixar um documento pendente ou corrigir
; o setor. Nenhum item de resumo sai daqui; o macro é quem agrega.
EnviarContasNaTela(janela, contas, setorAtual, setorEnvio, tipo, eventos) {
    for conta in contas {
        VerificarParada()
        EnviarConta(janela, conta)
        EnviarContaAteConcluir(janela, conta, setorAtual, setorEnvio, tipo, eventos)
    }
}

; O Enter pode chegar antes da conta: o popup de aviso significa que a conta
; não entrou e ela é reenviada. O segundo aviso da mesma conta vira item e o
; lote segue. O popup de erro é o único que paga OCR.
EnviarContaAteConcluir(janela, conta, setorAtual, setorEnvio, tipo, eventos) {
    tentativas := 0
    Loop {
        classificacao := ClassificarModalEnvio(Configuracao.TimeoutModalEnvioMs)
        if classificacao = ""
            return true

        if classificacao = "aviso" {
            FecharModalEnvio()
            EnviarConta(janela, conta)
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
    FecharModalEnvio()

    protocoloPendente := leituraPopup["protocoloPendente"]
    if protocoloPendente != "" {
        ; A conta que o popup cita deve ser a conta em processamento: é a
        ; âncora independente do OCR (a conta é conhecida, não lida). Se o
        ; popup não cita conta, ou cita outra, não agir — registrar e seguir.
        contaPopup := ExtrairContaPopup(leituraPopup["texto"])
        if (contaPopup != "" && contaPopup != conta) {
            Registrar(Configuracao.NivelRegistroDetalhe, "Envio: popup de pendência não confirmado para a conta " conta " (conta no popup: " contaPopup ").")
            RegistrarEvento(eventos, "Envio", "popup_nao_confirmado", Map(
                "conta", conta, "motivo", "pendencia_conta_divergente"))
            return false
        }
        ; Sem coletar contas: aqui a pendência é o que importa, e coletar
        ; custaria uma varredura da grade que o macro não pediu.
        BaixarProtocolo(protocoloPendente, false)
        RegistrarEvento(eventos, "Envio", "documento_pendente_baixado", Map(
            "conta", conta, "protocolo", protocoloPendente))
        return true
    }

    setorRecebido := leituraPopup["setorRecebido"]
    if setorRecebido != "" {
        ; A conta que o popup cita deve ser a conta em processamento (mesma
        ; âncora independente do caso de pendência). Divergência: não corrigir.
        contaPopup := ExtrairContaPopup(leituraPopup["texto"])
        if (contaPopup != "" && contaPopup != conta) {
            Registrar(Configuracao.NivelRegistroDetalhe, "Envio: popup de setor divergente não confirmado para a conta " conta " (conta no popup: " contaPopup ").")
            RegistrarEvento(eventos, "Envio", "popup_nao_confirmado", Map(
                "conta", conta, "motivo", "setor_conta_divergente"))
            return false
        }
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

    throw ErroFatal("Popup não reconhecido ao enviar a conta " conta ". Texto lido: "
        mensagem, "CorrigirPopupDeErro")
}