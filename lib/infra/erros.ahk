; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Descricao segura de erros apresentada ao operador.

; What e Extra cobrem formatos diferentes: ErroFatal informa a funcao em What;
; erros do interpretador podem trazer o simbolo somente em Extra.
DescreverErro(erro, prefixoNaoError) {
    if !(erro is Error) {
        descricao := prefixoNaoError ": " Type(erro)
        if !IsObject(erro)
            descricao .= " " erro
        return descricao
    }

    origem := ""
    if (erro.What != "")
        origem .= "Origem: " erro.What
    ; Extra e texto no interpretador, mas erros do projeto passam Array ou Map para
    ; dizer qual valor falhou; concatenar objeto lanca TypeError aqui dentro e o
    ; resumo passaria a mostrar o TypeError no lugar da causa real.
    if erro.HasOwnProp("Extra") && !IsObject(erro.Extra) && erro.Extra != ""
        origem .= (origem = "" ? "" : "`n") "Simbolo: " erro.Extra
    if (erro.File != "" && erro.Line != "")
        origem .= (origem = "" ? "" : "`n") "Arquivo: " erro.File " linha " erro.Line

    return (origem = "" ? erro.Message : erro.Message "`n`n" origem)
}
