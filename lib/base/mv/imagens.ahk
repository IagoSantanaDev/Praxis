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

; Monta as opcoes de busca de um arquivo: a variacao de cor e, quando a imagem
; declara uma, a cor de fundo que vira curinga.
;
; A variacao absorve o desvio de paleta das outras maquinas: ele desloca os
; pixels juntos, entao o que exigia cor exata passa a precisar de algumas
; dezenas. O `*Trans` elimina a parte que a variacao nao cobre — o fundo das
; capturas de rotulo, que e a maior parte dos pixels e nao prova nada sobre o
; estado da tela. So o texto fica na comparacao.
OpcoesBuscaImagem(caminho) {
    SplitPath(caminho, &nomeArquivo)
    opcoes := "*" Configuracao.ImagemVariacao
    transparencias := Configuracao.TransparenciaImagem
    if transparencias.Has(nomeArquivo)
        opcoes .= " *Trans" transparencias[nomeArquivo]
    return opcoes " " caminho
}

; A imagem e procurada na area client da janela **ativa**: uma tela que saiu
; da frente nao tem imagem a procurar. Antes, essa situacao era lida como
; "sem foco" e matava o lote — e era o que acontecia: um `Save` que o MV
; aplicou pode ter dado certo, e o lote morria por foco (probe
; `baixa_fluxo`, que esperava a falha de `SalvarBaixa` e recebia a de
; `AguardarImagem`).
;
; Tres desfechos, e quem chama nomeia cada um:
; - a janela sumiu: devolve 0, como quando a imagem nao aparece no prazo;
; - a janela saiu da frente: tenta traze-la de volta e continua a procura ate
;   o prazo da imagem;
; - o foco nao voltou ate esse prazo: fatal, com o texto que o projeto ja usava.
;
; Cada tentativa de recuperar o foco usa no maximo o tempo de estabilidade da
; tela (300 ms) e o tempo que resta do prazo da imagem.
AguardarImagem(janela, caminhos, timeoutMs) {
    for caminho in caminhos {
        if !FileExist(caminho)
            throw ErroFatal(StrReplace(Configuracao.TextoMvImagemAusente, "{caminho}", caminho), "AguardarImagem")
    }

    modoPixelAnterior := CoordMode("Pixel", "Client")
    ; As opcoes sao montadas uma vez: a varredura se repete a cada poll, e o
    ; caminho nao muda.
    opcoesBusca := []
    for caminho in caminhos
        opcoesBusca.Push(OpcoesBuscaImagem(caminho))
    try {
        inicio := A_TickCount
        Loop {
            VerificarParada()
            if !WinExist(janela)
                return 0
            decorrido := (A_TickCount - inicio) & 0xFFFFFFFF
            restante := timeoutMs - decorrido
            if (restante < 0)
                restante := 0
            if !TrazerAFrente(janela, Min(Configuracao.EstabilidadeTelaMs, restante)) {
                decorrido := (A_TickCount - inicio) & 0xFFFFFFFF
                if (decorrido >= timeoutMs)
                    throw ErroFatal(Configuracao.TextoMvImagemEsperaSemFoco, "AguardarImagem")
                restante := timeoutMs - decorrido
                if (restante > 0)
                    Sleep(Min(Configuracao.PollImagemMs, restante))
                continue
            }
            area := AreaCliente(janela)
            for indice, opcoes in opcoesBusca {
                if ImageSearch(&x, &y, area[1], area[2], area[3], area[4], opcoes)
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
; PollImagem até o fim do prazo. O retorno do clique não substitui a prova
; visual: o comando pode reportar falha mesmo quando o MV já aplicou a ação.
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
; seguinte. Se a imagem não aparecer no prazo, o helper devolve falso para o
; chamador nomear a falha; não há novo clique.
;
; O clique nao e repetido, mas a imagem sempre e aguardada depois dele,
; mesmo quando `acionar` devolve falso. O estado observado decide se a
; transicao ocorreu; repetir o clique poderia duplicar uma acao destrutiva.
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
ClicarEConferir(janela, acionar, caminhos, prazoMs) {
    VerificarParada()
    acionar()
    return !!AguardarImagem(janela, caminhos, prazoMs)
}