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

; Retangulo de busca da imagem em coordenadas client, ou 0 quando a busca e a
; area toda (`ancora = client`) ou quando a imagem nao declara regiao. As
; demais regioes usam a altura H que AreaCliente ja le. Os limites X opcionais
; sao absolutos no Client; sem eles, a busca vai de 0 ate a largura W.
; `base` ancora pela altura e `topo` usa topo e altura.
RegiaoBuscaImagem(nomeArquivo, areaCliente) {
    regras := Configuracao.RegiaoImagem
    if !regras.Has(nomeArquivo)
        return 0
    regra := regras[nomeArquivo]
    if regra.Has("retangulo")
        return regra["retangulo"]
    if (regra["ancora"] = "client")
        return 0
    largura := areaCliente[3]
    altura := areaCliente[4]
    x1 := regra.Get("esquerda", 0)
    x2 := regra.Get("direita", largura)
    if (regra["ancora"] = "base")
        return [x1, Max(0, altura - regra["altura"]), x2, altura]
    return [x1, regra["topo"], x2, regra["topo"] + regra["altura"]]
}

; Como a regiao foi usada, para a linha tecnica: "client" quando a busca foi a
; area toda, "x1,y1,x2,y2" quando ela foi restrita.
DescreverRegiao(regiao) {
    return regiao ? JoinTextos(regiao, ",") : "client"
}

; Uma descricao por imagem, na ordem de `nomes`, separadas por ";". Vazio
; quando ainda nao houve medida do client: a linha nao afirma o que nao mediu.
DescreverRegioes(nomes, areaCliente) {
    if !areaCliente
        return ""
    descricoes := []
    for nomeArquivo in nomes
        descricoes.Push(DescreverRegiao(RegiaoBuscaImagem(nomeArquivo, areaCliente)))
    return JoinTextos(descricoes, ";")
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
;
; A linha `imagem` sai sempre que a chamada foi uma espera de verdade. Falha que
; voltou dentro de um poll e sonda, nao espera: `ffcv_remessa` e
; `fechar_remessa` chamam com 50 ms e com 0 dentro de lacos de repeticao, e
; gravar cada sonda inundaria o log com centenas de linhas por nada. O achado
; nao tem esse problema, porque acontece uma vez por passo.
AguardarImagem(janela, caminhos, timeoutMs) {
    inicio := A_TickCount
    nomes := []
    for caminho in caminhos {
        SplitPath(caminho, &nomeArquivo)
        nomes.Push(nomeArquivo)
        if !FileExist(caminho) {
            RegistrarObservacaoTecnica("imagem", Map("arquivo", nomeArquivo
                , "desfecho", "arquivo_ausente", "prova", "nenhuma"), janela, inicio)
            throw ErroFatal(StrReplace(Configuracao.TextoMvImagemAusente, "{caminho}", caminho), "AguardarImagem")
        }
    }
    listaNomes := JoinTextos(nomes, ",")

    modoPixelAnterior := CoordMode("Pixel", "Client")
    ; As opcoes sao montadas uma vez: a varredura se repete a cada poll, e o
    ; caminho nao muda.
    opcoesBusca := []
    for caminho in caminhos
        opcoesBusca.Push(OpcoesBuscaImagem(caminho))
    try {
        ; Ultima medida do client, 0 enquanto nenhuma leitura aconteceu. A linha
        ; de falha antes da primeira medida nao inventa "client": o campo fica
        ; ausente, como em DadosTecnicosTela.
        areaMedida := 0
        Loop {
            VerificarParada()
            if !WinExist(janela) {
                dadosSumiu := Map("arquivo", listaNomes
                    , "desfecho", "sumiu", "prova", "nenhuma")
                if areaMedida
                    dadosSumiu["regiao"] := DescreverRegioes(nomes, areaMedida)
                RegistrarObservacaoTecnica("imagem", dadosSumiu, janela, inicio)
                return 0
            }
            decorrido := (A_TickCount - inicio) & 0xFFFFFFFF
            restante := timeoutMs - decorrido
            if (restante < 0)
                restante := 0
            if !TrazerAFrente(janela, Min(Configuracao.EstabilidadeTelaMs, restante)) {
                decorrido := (A_TickCount - inicio) & 0xFFFFFFFF
                if (decorrido >= timeoutMs) {
                    dadosSemFoco := Map("arquivo", listaNomes
                        , "desfecho", "sem_foco", "prova", "nenhuma")
                    if areaMedida
                        dadosSemFoco["regiao"] := DescreverRegioes(nomes, areaMedida)
                    RegistrarObservacaoTecnica("imagem", dadosSemFoco, janela, inicio)
                    throw ErroFatal(Configuracao.TextoMvImagemEsperaSemFoco, "AguardarImagem")
                }
                restante := timeoutMs - decorrido
                if (restante > 0)
                    Sleep(Min(Configuracao.PollImagemMs, restante))
                continue
            }
            area := AreaCliente(janela)
            areaMedida := area
            for indice, opcoes in opcoesBusca {
                regiao := RegiaoBuscaImagem(nomes[indice], area)
                busca := regiao ? regiao : area
                if ImageSearch(&x, &y, busca[1], busca[2], busca[3], busca[4], opcoes) {
                    RegistrarObservacaoTecnica("imagem", Map("arquivo", nomes[indice]
                        , "desfecho", "achou", "indice", indice
                        , "prova", "imagem:" nomes[indice]
                        , "regiao", DescreverRegiao(regiao)), janela, inicio)
                    return indice
                }
            }
            if (((A_TickCount - inicio) & 0xFFFFFFFF) >= timeoutMs) {
                ; Comparacao estrita: a sonda que voltou dentro de um poll nao
                ; deixou linha em lugar nenhum, entao nada a gravar.
                if (((A_TickCount - inicio) & 0xFFFFFFFF) > Configuracao.PollImagemMs) {
                    dadosPrazo := Map("arquivo", listaNomes
                        , "desfecho", "prazo", "prova", "nenhuma")
                    if areaMedida
                        dadosPrazo["regiao"] := DescreverRegioes(nomes, areaMedida)
                    RegistrarObservacaoTecnica("imagem", dadosPrazo, janela, inicio)
                }
                return 0
            }
            Sleep(Configuracao.PollImagemMs)
        }
    } finally {
        CoordMode("Pixel", modoPixelAnterior)
    }
}

; Devolve o primeiro tipo reconhecido na ordem recebida, ou vazio ao vencer o prazo.
ClassificarIconeModalMv(janela, tipos, timeoutMs) {
    if !(tipos is Array) || (tipos.Length = 0)
        throw ValueError("Tipos de ícone do modal devem ser um Array não vazio."
            , "ClassificarIconeModalMv", tipos)

    caminhos := []
    for tipo in tipos
        caminhos.Push(CaminhoImagemMv("modal_" tipo))

    indice := AguardarImagem(janela, caminhos, timeoutMs)
    return indice ? tipos[indice] : ""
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
;
; Este helper não grava linha própria: as duas linhas do fato já saem das
; primitivas que ele compõe — o clique como `MV: clique.` (ou `atalho`,
; `clique_celula`) e a confirmação como `MV: imagem. desfecho=achou`. Uma
; terceira linha repetiria o mesmo desfecho. Efeito aceito: a linha `imagem`
; não nomeia o botão, porque `acionar` é uma lambda sem texto.
ClicarEConferir(janela, acionar, caminhos, prazoMs) {
    VerificarParada()
    acionar()
    return !!AguardarImagem(janela, caminhos, prazoMs)
}