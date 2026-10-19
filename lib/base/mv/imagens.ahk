; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ResolverCaminhoImagem(caminhos) {
    if !(caminhos is Array) || (caminhos.Length = 0)
        throw ValueError("Caminhos de imagem devem ser um Array nao vazio", "ResolverCaminhoImagem")
    for caminho in caminhos {
        if FileExist(caminho)
            return caminho
    }
    throw ErroFatal(StrReplace(Configuracao.TextoMvImagemAusente, "{caminho}", JoinTextos(caminhos, " ou "))
        , "ResolverCaminhoImagem")
}

CaminhoImagemConfigurada(grupo, nome, mensagemDesconhecida, whatErro) {
    if !(nome is String)
        throw ValueError(mensagemDesconhecida, whatErro, nome)

    imagens := Configuracao.CaminhosImagem
    chave := grupo "." nome
    if !imagens.Has(chave)
        throw ValueError(mensagemDesconhecida, whatErro, nome)

    caminhos := []
    for caminho in imagens[chave]
        caminhos.Push(Configuracao.PastaAplicacao "\" caminho)
    return ResolverCaminhoImagem(caminhos)
}

CaminhoImagemMv(tipo) {
    return CaminhoImagemConfigurada("mv", tipo
        , "Imagem do MV desconhecida", "CaminhoImagemMv")
}

AguardarImagem(janela, caminhos, area, timeoutMs) {
    for caminho in caminhos {
        if !FileExist(caminho)
            throw ErroFatal(StrReplace(Configuracao.TextoMvImagemAusente, "{caminho}", caminho), "AguardarImagem")
    }

    modoPixelAnterior := CoordMode("Pixel", "Client")
    try {
        inicio := A_TickCount
        Loop {
            VerificarParada()
            if !WinActive(janela)
                throw ErroFatal(Configuracao.TextoMvImagemEsperaSemFoco, "AguardarImagem")
            for indice, caminho in caminhos {
                if ImageSearch(&x, &y, area[1], area[2], area[3], area[4], caminho)
                    return indice
            }
            if (((A_TickCount - inicio) & 0xFFFFFFFF) >= timeoutMs)
                return 0
            Sleep(Configuracao.PollImagemMs)
        }
    } finally {
        CoordMode("Pixel", modoPixelAnterior)
    }
}

; Clica uma vez e espera a imagem que confirma o efeito. O prazo é o do
; chamador, e a espera por ela é `AguardarImagem`, que varre a região a cada
; PollImagem até o fim do prazo.
;
; O clique vem como lambda porque existem três tipos dele — ClassNN, rótulo e
; coordenada — e três funções quase iguais seriam duplicata real.
;
; O clique **não é repetido**. A versão anterior reacionava o clique até 12 s
; enquanto a imagem não aparecesse, e isso era perigoso justamente nos passos
; que este helper atende: `SalvarRemessa`, `CriarRemessaNova`,
; `ExcluirRemessaVazia`, `AvancarBloco` e o Salvar e o Excluir do Envio. Se o MV
; demorasse mais que a janela de verificação, a mesma ação era disparada de
; novo — remessa duplicada, bloco pulado, ou exclusão da remessa ou da conta
; seguinte. Um clique que não pegou é um clique que não pegou: quem chama decide
; o que fazer, e a tela da Baixa já faz essa separação por conta própria em
; `SalvarBaixa`, que trata clique falho e imagem ausente como desfechos
; diferentes e por isso não usa este helper.
;
; O retorno de `acionar` agora é respeitado: `ClicarBotao` devolve falso quando
; a janela não veio para frente ou quando o `ControlClick` lançou, e esperar a
; imagem depois de um clique que não saiu só consome o prazo inteiro.
;
; `prazoMs` mudou de sentido quando o clique deixou de repetir, e é o ponto onde
; isso é fácil de ler errado. Antes ele era o **teto do laço**: cada volta
; esperava `VerificacaoCliqueImagemMs` (1000 ms) pela imagem e só repetia o
; clique se ela não aparecesse, até somar `prazoMs`. Hoje ele é a **espera
; única** pela imagem depois do único clique. Os 13 chamadores passam
; `Configuracao.TimeoutTelaMs`, 12 s — então uma falha de confirmação custa 12 s,
; não 1 s. Isso é escolha, não resto: esperar mais não repete o clique, e a
; espera não repetida é o que elimina a duplicação. A chave
; `tempos_ms.verificacao_clique_imagem` foi removida do `configuracao.json`
; junto, porque ficara órfã — gerada, sem nenhum consumidor, com um teste
; `configuracao.ahk` verde em cima provando um valor que não mudava nada.
; `tests/checks/configuracao_orfa.py` impede que a próxima ocorra.
ClicarEConferir(janela, acionar, caminhos, area, prazoMs) {
    VerificarParada()
    if !acionar()
        return false
    return !!AguardarImagem(janela, caminhos, area, prazoMs)
}