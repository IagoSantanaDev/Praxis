; Categoria final decorre dos itens acumulados na execução, não da família do macro.
CategoriaDoLote() {
    for item in ItensAcumulados() {
        if (item["nivel"] = Configuracao.NivelItemAviso
            || item["nivel"] = Configuracao.NivelItemExigeAcao)
            return Configuracao.CategoriaOkComAvisos
    }
    return Configuracao.CategoriaOk
}
