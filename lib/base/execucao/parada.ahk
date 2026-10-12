; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ParadaPedida() {
    return EstadoAtual() = Configuracao.EstadoParando
}

VerificarParada() {
    if ParadaPedida()
        throw ParadaSolicitada("Parada solicitada.", "VerificarParada", "")
}
