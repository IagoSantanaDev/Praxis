; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
CaminhoImagemEnvio(tipo) {
    switch tipo {
        case "setor_atual":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemEnvioSetorAtualSource,
                Configuracao.CaminhoImagemEnvioSetorAtualDistribuicao
            ])
        case "setor_envio":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemEnvioSetorEnvioSource,
                Configuracao.CaminhoImagemEnvioSetorEnvioDistribuicao
            ])
        case "campo_conta":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemEnvioCampoContaSource,
                Configuracao.CaminhoImagemEnvioCampoContaDistribuicao
            ])
        default:
            throw ValueError("Imagem da tela de envio desconhecida", "CaminhoImagemEnvio", tipo)
    }
}