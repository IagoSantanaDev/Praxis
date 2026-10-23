; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Fluxo de tela da Protocolação de Envio de Documentos. Ele envia as contas do
; macro, fecha o registro e devolve o número do protocolo gerado — e só isso.
; Quem separa contas por remessa, quem escolhe o tipo e quem decide imprimir é
; o macro, porque tudo isso muda por execução.
;
; Exceções conhecidas à regra de camadas:
; - a pendência chama BaixarProtocolo e a correção de setor reentra neste fluxo:
;   as duas vivem em partes.ahk, junto do passo que reage ao popup do MV;
; - a impressão do registro continua no fluxo e chama ImprimirRelatorioEnvio.
; As três são a reação do próprio MV ao que esta tela fez, e as telas existem.

EnviarContasDocumentos(contas, setorAtual, setorEnvio, tipo, imprimir := false, quantidadeCopias := "", podeFechar := "") {
    ; A validacao vem antes do log e de qualquer leitura de `contas.Length`:
    ; entrada que nao e lista falha com ValueError nomeado, nao com erro de
    ; propriedade sem o valor recusado.
    ValidarEnvioDocumentos(contas, setorAtual, setorEnvio, tipo)
    inicio := A_TickCount
    RegistrarInicioFluxo("Envio de Documentos", "contas=" contas.Length ", tipo=" tipo ", imprimir=" (imprimir ? "sim" : "nao") ", copias=" (quantidadeCopias = "" ? "<vazio>" : quantidadeCopias))

    clipboardSalvo := ClipboardAll()
    eventos := []
    try {
        janela := GarantirModulo(MV_JANELA_MOVDOC, "MOV DOC"
            , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
        assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])

        AbrirTelaEnvio(janela)
        InformarSetor(janela, setorAtual, CaminhoImagemEnvio("setor_atual"), "setor atual")
        InformarSetor(janela, setorEnvio, CaminhoImagemEnvio("setor_envio"), "setor de envio")
        MarcarCodigoBarras(janela)
        SelecionarTipo(janela, tipo)
        IrParaCampoConta(janela, CaminhoImagemEnvio("campo_conta"))

        EnviarContasNaTela(janela, contas, setorAtual, setorEnvio, tipo, eventos)

        ExcluirLinhaVazia(janela)
        SalvarEnvio(janela)
        protocolo := LerProtocoloGerado(janela)

        if imprimir {
            Registrar(Configuracao.NivelRegistroEtapa, "Envio: imprimindo o registro (copias="
                (quantidadeCopias = "" ? "<da tela>" : quantidadeCopias) ").")
            AcionarImpressaoRegistro(janela)
            ; Confirmação da impressão e o que aconteceu sem confirmação são do
            ; fluxo de impressão, que já trata tela, instância de fundo e
            ; cópias. O evento sobe para quem chamou e vira item no macro.
            impressao := ImprimirRelatorioEnvio(quantidadeCopias)
            for evento in impressao["eventos"]
                eventos.Push(evento)
            RetomarTelaEnvio(janela, IMPRESSAO_JANELA_ENVIO)
        }

        resultado := Map("resultado", protocolo, "eventos", eventos)

        ; Quem decide se a tela fecha e o macro que chamou (politica podeFechar).
        ; Default = fecha sempre. A auto-chamada de correcao de setor (mais
        ; abaixo) nao passa politica e fecha como hoje.
        if (podeFechar = "" || (IsObject(podeFechar) && podeFechar(resultado)))
            FecharTelaEnvio(janela, assinaturaAntes)
        else
            Registrar(Configuracao.NivelRegistroDetalhe, "Envio: tela mantida aberta; a politica podeFechar recusou.")

        Registrar(Configuracao.NivelRegistroDetalhe, "Envio: protocolo gerado " protocolo " em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
        RegistrarFimFluxo("Envio de Documentos", ((A_TickCount - inicio) & 0xFFFFFFFF), "protocolo=" protocolo)
        return resultado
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
