; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
BaixarProtocolo(protocolo, coletarContas := true, notificarUI := true) {
    if !ProtocoloBaixaValido(protocolo)
        throw ValueError("Protocolo invalido: " protocolo, "BaixarProtocolo", protocolo)

    inicio := A_TickCount
    RegistrarInicioFluxo("Baixa de Documentos"
        , "protocolo=" protocolo ", coletarContas=" (coletarContas ? "sim" : "nao"))
    clipboardSalvo := ClipboardAll()
    try {
        janela := GarantirModulo(MV_JANELA_MOVDOC, "MOV DOC"
            , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: modulo MOV DOC garantido. hwnd=" janela ".")
        assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: assinatura da tela antes: " assinaturaAntes ".")
        AbrirTelaBaixa(janela)
        Registrar(Configuracao.NivelRegistroEtapa, "Baixa: tela de Baixa aberta para o protocolo " protocolo ".")
        ConsultarProtocolo(janela, protocolo)
        Registrar(Configuracao.NivelRegistroEtapa, "Baixa: consulta (F8) concluida para o protocolo " protocolo ".")
        coleta := coletarContas
            ? ColetarGrid(janela, protocolo)
            : PercorrerGrid(janela, protocolo, notificarUI)
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: coleta concluida para o protocolo " protocolo
            ". marcadas=" coleta["marcadas"] ", linhas=" coleta["linhas"].Length
            ", jaRecebidas=" coleta["jaRecebidas"] ", devolvidas=" coleta["devolvidas"] ".")
        FinalizarBaixa(janela, protocolo, coleta, coletarContas, notificarUI)
        Registrar(Configuracao.NivelRegistroEtapa, "Baixa: finalizacao concluida para o protocolo " protocolo ".")
        SairDaBaixa(janela, assinaturaAntes)
        Registrar(Configuracao.NivelRegistroEtapa, "Baixa: tela de Baixa fechada para o protocolo " protocolo ".")
        RegistrarFimFluxo("Baixa de Documentos", A_TickCount - inicio, "protocolo=" protocolo ", marcadas=" coleta["marcadas"] ", linhas=" coleta["linhas"].Length)
        return coleta["linhas"]
    } finally {
        A_Clipboard := clipboardSalvo
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: clipboard restaurado para o protocolo " protocolo ".")
    }
}