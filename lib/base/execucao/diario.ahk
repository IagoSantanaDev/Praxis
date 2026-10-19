; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Diario de execucao: fatos confirmados no MV durante o macro. O fluxo de tela
; registra o fato na hora da acao (com o contexto de log ativo) e o diario guarda
; a lista. So no erro fatal (ou na parada) o macro converte os fatos em itens da
; UI; no caminho normal ficam os itens de hoje. Fluxo de tela nao fala com a UI.
;
; Estado privado deste arquivo. Quem precisa do diario chama as funcoes abaixo.

diario_execucao := []

ZerarDiario() {
    global diario_execucao
    diario_execucao := []
}

; Registra um fato confirmado. `dados` e um Map com os fatos (tipo, remessa,
; protocolo, quantidade, ...). A linha de arquivo e gravada agora, com o
; contexto ativo, para que o rastro nao se perca se um fatal ocorrer depois.
RegistrarFato(tipo, dados := Map()) {
    global diario_execucao
    if !(dados is Map)
        throw ValueError("Dados do fato devem ser um Map", "RegistrarFato", tipo)

    evento := Map("tipo", tipo)
    linha := "Diario: fato " tipo "."
    for chave, valor in dados {
        evento[chave] := valor
        linha .= " " chave "=" valor
    }
    Registrar(Configuracao.NivelRegistroDetalhe, linha)
    diario_execucao.Push(evento)
}

; Devolve copia independente dos fatos acumulados.
FatosDoDiario() {
    global diario_execucao
    copia := []
    for fato in diario_execucao
        copia.Push(fato.Clone())
    return copia
}