; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
BaixarProtocolo(protocolo, coletarContas := true) {
    if !ProtocoloBaixaValido(protocolo)
        throw ValueError("Protocolo invalido: " protocolo, "BaixarProtocolo", protocolo)

    inicio := A_TickCount
    eventos := []
    RegistrarInicioFluxo("Baixa de Documentos"
        , "protocolo=" protocolo ", coletarContas=" (coletarContas ? "sim" : "nao"))
    clipboardSalvo := ClipboardAll()
    try {
        janela := GarantirModulo(MV_JANELA_MOVDOC, "MOV DOC"
            , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: modulo MOV DOC garantido. hwnd=" janela ".")
        assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: assinatura da tela antes: " DescreverValorRecusado(assinaturaAntes) ".")
        AbrirTelaBaixa(janela)
        Registrar(Configuracao.NivelRegistroEtapa, "Baixa: tela de Baixa aberta para o protocolo " protocolo ".")
        ConsultarProtocolo(janela, protocolo)
        Registrar(Configuracao.NivelRegistroEtapa, "Baixa: consulta (F8) concluida para o protocolo " protocolo ".")
        coleta := coletarContas
            ? ColetarGrid(janela, protocolo)
            : PercorrerGrid(janela, protocolo, eventos)
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: coleta concluida para o protocolo " protocolo
            ". marcadas=" coleta["marcadas"] ", linhas=" coleta["linhas"].Length
            ", jaRecebidas=" coleta["jaRecebidas"] ", devolvidas=" coleta["devolvidas"] ".")
        FinalizarBaixa(janela, protocolo, coleta, coletarContas, eventos)
        if ModalAberto()
            FecharPopupFim()
        Registrar(Configuracao.NivelRegistroEtapa, "Baixa: finalizacao concluida para o protocolo " protocolo ".")
        SairDaBaixa(janela, assinaturaAntes)
        Registrar(Configuracao.NivelRegistroEtapa, "Baixa: tela de Baixa fechada para o protocolo " protocolo ".")
        RegistrarFimFluxo("Baixa de Documentos", ((A_TickCount - inicio) & 0xFFFFFFFF), "protocolo=" protocolo ", marcadas=" coleta["marcadas"] ", linhas=" coleta["linhas"].Length)
        return Map("resultado", coleta["linhas"], "eventos", eventos)
    } finally {
        ; Restaurar o clipboard nao deve mascarar o erro original (inclusive
        ; ParadaSolicitada): se o Windows/rdpclip segurar o clipboard, registrar
        ; a falha e seguir, sem propagar.
        try {
            A_Clipboard := clipboardSalvo
            Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: clipboard restaurado para o protocolo " protocolo ".")
        } catch as erroClipboard {
            Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: falha ao restaurar o clipboard para o protocolo " protocolo ": " erroClipboard.Message ".")
        }
    }
}