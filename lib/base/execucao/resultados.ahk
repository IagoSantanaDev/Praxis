; Categoria final decorre dos itens acumulados na execução, não da família do macro.
CategoriaDoLote() {
    for item in ItensAcumulados() {
        if (item["nivel"] = Configuracao.NivelItemAviso
            || item["nivel"] = Configuracao.NivelItemExigeAcao)
            return Configuracao.CategoriaOkComAvisos
    }
    return Configuracao.CategoriaOk
}

; Estado que o dono da execução assume depois de uma categoria. São dois
; vocabulários e não um só: `erro` e `parado` existem nos dois por coincidência
; de texto, e `ok`/`ok_com_avisos` não são estado nenhum — viram `ociosa`.
;
; Antes o `aplicacao_ui.ahk` passava a categoria direto como estado e funcionava
; por essa coincidência. O custo de uma Category renomeada era um `ValueError`
; de `EncerrarExecucao` lançado dentro do callback de conclusão, que não tem
; `catch`: subia para o `SetTimer` e virava diálogo do interpretador, com a
; execução presa em `rodando` e a tela sem `fim`.
EstadoFinalDaCategoria(categoria) {
    switch categoria {
        case Configuracao.CategoriaOk, Configuracao.CategoriaOkComAvisos:
            return Configuracao.EstadoOciosa
        case Configuracao.CategoriaErro:
            return Configuracao.EstadoErro
        case Configuracao.CategoriaParado:
            return Configuracao.EstadoParado
    }
    throw ValueError("Categoria sem estado final conhecido: " categoria
        , "EstadoFinalDaCategoria", categoria)
}
