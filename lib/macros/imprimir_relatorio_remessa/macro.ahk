; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; A lista vem da interface; a tela consulta e imprime cada remessa em ordem.

ExecutarMacroImprimirRelatorioRemessa(parametros) {
    if !(parametros is Map) || !parametros.Has("remessas")
        throw ValueError("Parâmetro remessas ausente", "ExecutarMacroImprimirRelatorioRemessa")
    remessas := ListaDeRemessas(parametros["remessas"])
    inicio := A_TickCount
    RegistrarInicioFluxo("Imprimir Relatório da Remessa", "remessas=" remessas.Length)

    try {
        for remessa in remessas {
            Registrar(Configuracao.NivelRegistroEtapa
                , "Impressão de relatório: processando remessa " remessa ".")
            resultado := ConsultarEImprimirRelatorioDaRemessa(remessa)
            if resultado["confirmada"]
                AdicionarItem(Configuracao.NivelItemInformativo, remessa
                    , "Relatório de atendimentos impresso.")
            else
                AdicionarItensDeImpressao(resultado["eventos"], remessa)
            Registrar(Configuracao.NivelRegistroDetalhe
                , "Impressão de relatório: remessa " remessa " processada.")
        }

        resultadoMacro := Map("categoria", CategoriaDoLote()
            , "resumo", "Relatórios processados: " remessas.Length ".")
        RegistrarFimFluxo("Imprimir Relatório da Remessa"
            , (A_TickCount - inicio) & 0xFFFFFFFF, "remessas=" remessas.Length)
        return resultadoMacro
    } catch {
        Registrar(Configuracao.NivelRegistroErro
            , "Impressão de relatório: falha durante a execução.")
        throw
    }
}
