; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Devolve o texto do controle, e "" quando a leitura falha — controle fora da
; tela, janela trocada, Forms em transição. Os dois casos viram a mesma coisa
; aqui, e isso é deliberado para quem só quer comparar: as quatro chamadas de
; `LerTexto` no projeto usam o retorno como desigualdade, onde texto vazio e
; leitura falha dão a mesma resposta.
;
; Quem decide **"o campo esvaziou"** não pode usar esta: leia com `CampoVazio`,
; que separa as duas coisas.
LerTexto(janela, classNN) {
    try return ControlGetText(classNN, janela)
    catch
        return ""
}

; `true` só quando o controle foi lido e está vazio. `false` cobre os outros
; dois casos — campo com texto, e leitura que falhou — e para quem só pergunta
; "o campo esvaziou" os dois são a mesma resposta: ainda não esvaziou.
CampoVazio(janela, classNN) {
    try return ControlGetText(classNN, janela) = ""
    catch
        return false
}

; Aplica, confere relendo o estado do controle, e reaplica enquanto a leitura não
; casar. O MV engole ControlSetText e ControlSetChecked em silêncio: o comando
; chega, o Forms ignora e a tela não muda, e esperar o prazo inteiro só consome
; o tempo sem tentar de novo.
;
; Aqui o reaplicar é seguro, ao contrário do clique: os dois comandos escrevem
; o mesmo valor no mesmo controle, e aplicar duas vezes é o mesmo que aplicar
; uma. `ClicarEConferir` não pode fazer o mesmo, e por isso ele não reaciona.
;
; Aplicar e conferir são lambdas porque existem dois comandos e dois estados
; distintos. Devolve Map com `ok` e `tentativas`: o numero de aplicacoes e o que
; distingue "o MV aceitou de primeira" de "o MV engoliu 30 vezes", e nenhum dos
; dois cabe num bool. Os quatro chamadores devolvem bool, e o contrato externo
; deles nao muda.
AplicarEConferir(acionar, conferir, prazoMs) {
    inicio := A_TickCount
    tentativas := 0
    Loop {
        VerificarParada()
        tentativas += 1
        acionar()
        if Aguardar(conferir, Configuracao.VerificacaoControleMs, Configuracao.PollControleMs)
            return Map("ok", true, "tentativas", tentativas)
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= prazoMs)
            return Map("ok", false, "tentativas", tentativas)
    }
}

; Fecha a linha de acao no ponto de saida da primitiva: `comando` e `motivo`
; saem daqui para nao existirem dois lugares decidindo o mesmo par. Sem
; `finally`: o projeto evita `return` dentro de `try` com `finally`, e a linha
; sai explicita em cada ramo.
ConcluirAcaoTecnica(tipo, dados, motivo, antes, inicio, ok) {
    dados["comando"] := ok ? "ok" : "falha"
    if (motivo != "")
        dados["motivo"] := motivo
    RegistrarAcaoTecnica(tipo, dados, antes, inicio)
    return ok
}

EscreverTexto(janela, classNN, texto) {
    inicio := A_TickCount
    antes := AntesDaAcaoTecnica(janela)
    resultado := AplicarEConferir(
        () => TentarEscreverTexto(janela, classNN, texto)
        , () => StrCompare(LerTexto(janela, classNN), texto, "On") = 0
        , Configuracao.TimeoutControleMs)
    dados := Map("janela", janela, "alvo", classNN, "valor", texto
        , "prova", "releitura", "tentativas", resultado["tentativas"])
    return ConcluirAcaoTecnica("texto", dados
        , resultado["ok"] ? "" : "leitura_nao_casou", antes, inicio, resultado["ok"])
}

; Um comando que lança é "não aplicou desta vez", não "não vai aplicar nunca":
; é a mesma leitura que ClicarEConferir faz do clique. O preço é que um
; controle que já sumiu da tela custa TimeoutControle para ser dado como
; ausente, em vez de falhar na hora.
TentarEscreverTexto(janela, classNN, texto) {
    try ControlSetText(texto, classNN, janela)
    catch
        return false
    return true
}

; Traz a tela para frente e só depois digita. A ordem é o contrato: uma tecla
; enviada com a tela em segundo plano vai para a janela que estiver na frente,
; e o Forms engole a tecla sem dar sinal nenhum. `TrazerAFrente` só reativa
; quando a janela não está na frente (`janelas.ahk:6`).
EnviarAtalho(janela, atalho) {
    inicio := A_TickCount
    antes := AntesDaAcaoTecnica(janela)
    dados := Map("janela", janela, "alvo", atalho, "prova", "nenhuma", "foco", "falha")
    if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        return ConcluirAcaoTecnica("atalho", dados, "foco_recusado", antes, inicio, false)
    dados["foco"] := "ok"
    Send(atalho)
    Sleep(Configuracao.AssentamentoTeclaMs)
    return ConcluirAcaoTecnica("atalho", dados, "", antes, inicio, true)
}

; O texto colado não tem endereço: `SendText` escreve no controle que estiver
; com foco, e a função não descobre qual foi. Antes ela nem tentava — devolvia
; `true` desde que a janela tivesse vindo para frente, e uma conta perdida no
; combo passava batida e ainda recebia um {Enter} em seguida.
;
; A conferência é o espelho do ClicarBotaoPorTexto (controles.ahk:73), com o
; rótulo do Button trocado pelo conteúdo do Edit: percorre os controles e
; pergunta se algum Edit ficou com o texto colado. Nenhum com o texto significa
; que o foco não estava no campo, e a tentativa seguinte refaz a seleção antes
; de colar de novo.
EnviarTexto(janela, texto) {
    inicio := A_TickCount
    antes := AntesDaAcaoTecnica(janela)
    resultado := AplicarEConferir(
        () => ColarTexto(janela, texto)
        , () => CampoComTexto(janela, texto)
        , Configuracao.TimeoutControleMs)
    ; Sem `alvo`: `SendText` escreve no controle com foco e a funcao nao
    ; descobre qual foi. Inventar um ClassNN seria afirmar o que ela nao sabe.
    dados := Map("janela", janela, "valor", texto
        , "prova", "releitura", "tentativas", resultado["tentativas"])
    return ConcluirAcaoTecnica("texto_foco", dados
        , resultado["ok"] ? "" : "leitura_nao_casou", antes, inicio, resultado["ok"])
}

; `Home` + `Shift+End` seleciona a linha inteira e colar por cima substitui.
; `Ctrl+A` não serve: no Forms o atalho chega, o controle fica como estava, e o
; texto antigo continua concatenado com o novo. A seleção é a mesma de
; LerCampoPorClique (controles.ahk:212), que já foi medida no roteiro.
; `SendText` e não `Send`: nenhum caractere do texto vira tecla, e texto com
; {Enter}, ^ ou + é conteúdo, não comando.
;
; O retorno é consultado só por `AplicarEConferir` no chamador, e ele **não** usa
; o valor: a porta de verdade é a releitura de `CampoComTexto`. `false` aqui
; significa "não consegui colar desta vez", não "não colei".
ColarTexto(janela, texto) {
    if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        return false
    Send("{Home}{Shift down}{End}{Shift up}")
    SendText(texto)
    Sleep(Configuracao.AssentamentoTeclaMs)
    return true
}

; Devolve `true` quando algum Edit da janela ficou com o texto, e não quando um
; Edit específico ficou: aqui o campo não se anuncia por ClassNN, e o valor
; colado é único nos dois usos — o número da remessa e a conta. A consequência
; conhecida é que um outro Edit que já tivesse esse texto faria a conferência
; passar com o foco no lugar errado; nenhum dos dois valores se repete na tela.
CampoComTexto(janela, texto) {
    try {
        for hwnd in WinGetControlsHwnd(janela) {
            try {
                if (SubStr(ControlGetClassNN(hwnd), 1, 4) != "Edit")
                    continue
                if (StrCompare(ControlGetText(hwnd), texto) = 0)
                    return true
            } catch {
                continue
            }
        }
    } catch {
        return false
    }
    return false
}

ClicarBotao(janela, classNN) {
    inicio := A_TickCount
    antes := AntesDaAcaoTecnica(janela)
    dados := Map("janela", janela, "alvo", classNN, "prova", "nenhuma", "foco", "falha")
    try {
        if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
            return ConcluirAcaoTecnica("clique", dados, "foco_recusado", antes, inicio, false)
        dados["foco"] := "ok"
        VerificarParada()
        atrasoControleAnterior := SetControlDelay(-1)
        try {
            ControlClick(classNN, janela, , , 1, "NA")
            Sleep(Configuracao.AssentamentoTeclaMs)
        } finally {
            SetControlDelay(atrasoControleAnterior)
        }
    } catch ParadaSolicitada {
        ; A gravacao fica protegida aqui e so aqui: uma excecao dela
        ; substituiria a parada, que e a informacao que o fluxo carrega.
        try ConcluirAcaoTecnica("clique", dados, "parada", antes, inicio, false)
        catch Any {
        }
        throw
    } catch {
        return ConcluirAcaoTecnica("clique", dados, "comando_recusado", antes, inicio, false)
    }

    return ConcluirAcaoTecnica("clique", dados, "", antes, inicio, true)
}

; O contrato de "todo fluxo de tela fecha a propria tela e deixa o modulo
; aberto" (decisao 1.3): aciona o botao de saida e so termina quando a janela
; volta a assinatura que tinha antes da navegacao. As cinco telas que fecham a
; propria tela escreviam esses dois passos a mao, e foi por isso que a decisao
; 1.81 custou cinco edicoes para acrescentar a conferencia de retorno.
;
; O texto das duas falhas e composto, e o prazo entra nas duas mensagens — so a
; Baixa o trazia. `nomeFuncao` vai separado de `nomeTela` porque o `Error.What`
; e o nome da peca que o probe prende (`baixa_partes.ahk:89`), enquanto a
; mensagem nomeia a tela que ficou aberta.
FecharTelaDoMv(janela, botao, assinaturaAntes, nomeTela, nomeFuncao) {
    inicio := A_TickCount
    if !ClicarBotao(janela, botao) {
        RegistrarObservacaoTecnica("fechamento", Map("alvo", nomeTela
            , "desfecho", "nao_voltou", "prova", "nenhuma"), janela, inicio)
        throw ErroFatal(StrReplace(Configuracao.TextoMvFechamentoSaida, "{tela}", nomeTela)
            , nomeFuncao)
    }
    if !AguardarAssinatura(janela, assinaturaAntes, Configuracao.TimeoutTelaMs) {
        RegistrarObservacaoTecnica("fechamento", Map("alvo", nomeTela
            , "desfecho", "nao_voltou", "prova", "assinatura"), janela, inicio)
        throw ErroFatal(StrReplace(StrReplace(Configuracao.TextoMvFechamentoRetorno, "{tela}", nomeTela)
            , "{timeout}", Configuracao.TimeoutTelaMs / 1000), nomeFuncao)
    }
    ; Quem mediu o retorno foi AguardarAssinatura, nao o clique: por isso a
    ; linha e de observacao, e o clique ja saiu como `clique`.
    RegistrarObservacaoTecnica("fechamento", Map("alvo", nomeTela
        , "desfecho", "voltou", "prova", "assinatura"), janela, inicio)
    return true
}

; Clica pelo rotulo que o operador ve, e nao por ClassNN. No MV o ButtonN e
; reatribuido a cada render e o Window Spy do mesmo popup mostra Button1 e
; Button2 com rotulos trocados; o rotulo e o que nao muda. O "&" do mnemonico
; e ignorado, e a comparacao ignora a caixa: o mesmo botao aparece como "&Sim"
; e como "SIM" nos dumps; a comparacao sem diferenciar caixa aceita as duas
; formas. StrCompare recebe false, e nao "On": medido em 2.0.30, "On" vale
; como verdadeiro e compara com caixa.
; Devolve falso quando a janela nao esta, o botao nao existe ou ele esta
; desabilitado, para o chamador nomear a falha.
ClicarBotaoPorTexto(janela, texto) {
    inicio := A_TickCount
    antes := AntesDaAcaoTecnica(janela)
    dados := Map("janela", janela, "alvo", texto, "prova", "nenhuma", "foco", "falha")
    try {
        if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
            return ConcluirAcaoTecnica("clique_texto", dados, "foco_recusado", antes, inicio, false)
        dados["foco"] := "ok"
        VerificarParada()
        hwnd := HwndBotaoPorTexto(janela, texto)
        if !hwnd
            return ConcluirAcaoTecnica("clique_texto", dados, "botao_ausente", antes, inicio, false)
        if !ControlGetEnabled(hwnd, janela)
            return ConcluirAcaoTecnica("clique_texto", dados, "botao_desabilitado", antes, inicio, false)
        ControlClick(hwnd, , , , 1, "NA")
        Sleep(Configuracao.AssentamentoTeclaMs)
        return ConcluirAcaoTecnica("clique_texto", dados, "", antes, inicio, true)
    } catch ParadaSolicitada {
        try ConcluirAcaoTecnica("clique_texto", dados, "parada", antes, inicio, false)
        catch Any {
        }
        throw
    } catch {
        return ConcluirAcaoTecnica("clique_texto", dados, "comando_recusado", antes, inicio, false)
    }
}

EstadoBotaoPorTexto(janela, texto) {
    try {
        hwnd := HwndBotaoPorTexto(janela, texto)
        if !hwnd
            return ""
        return ControlGetEnabled(hwnd, janela) ? "habilitado" : "desabilitado"
    } catch ParadaSolicitada {
        throw
    } catch {
        return ""
    }
}

HwndBotaoPorTexto(janela, texto) {
    try {
        for hwnd in WinGetControlsHwnd(janela) {
            try {
                if (SubStr(ControlGetClassNN(hwnd), 1, 6) != "Button")
                    continue
                if (StrCompare(StrReplace(ControlGetText(hwnd), "&"), StrReplace(texto, "&"), false) = 0)
                    return hwnd
            } catch ParadaSolicitada {
                throw
            } catch {
                continue
            }
        }
    } catch ParadaSolicitada {
        throw
    } catch {
        return 0
    }
    return 0
}

CheckboxHabilitado(janela, classNN) {
    try return ControlGetEnabled(classNN, janela)
    catch
        return ""
}

; ComboBox devolve o texto da opcao selecionada, nunca o indice. Texto vazio
; significa "nao leu", e quem chama decide o que fazer com isso.
LerEscolhaCombo(janela, classNN) {
    try return ControlGetChoice(classNN, janela)
    catch
        return ""
}

; Escolher por texto e a unica forma que nao depende de foco: a letra digitada
; vai para o controle que estiver com foco, e no Forms isso pode ser um campo
; de texto que ja estava preenchido.
;
; Num ComboBox do AutoHotkey, `ControlChooseString` LANÇA
; quando a opção não existe no combo, e casa sem diferenciar caixa. Ou seja, a
; opção ausente já era recusada pelo comando, e a releitura não é o que fecha
; esse caso.
;
; A releitura existe pelo outro motivo, que é do Forms do MV e **não foi medido
; aqui**: o combo lá pode engolir a escolha em silêncio, como engole o clique. A
; prova é releitura com espera, pelo mesmo motivo de MarcarCheckbox. E ela morava
; fora, em dois lugares com duas formas (ConfirmarEscolhaCombo no FFCV, uma
; espera inline no Envio); agora está aqui, e também é o que dá retry.
EscolherOpcaoCombo(janela, classNN, opcao) {
    inicio := A_TickCount
    antes := AntesDaAcaoTecnica(janela)
    resultado := AplicarEConferir(
        () => TentarEscolherOpcaoCombo(janela, classNN, opcao)
        , () => StrCompare(LerEscolhaCombo(janela, classNN), opcao, "On") = 0
        , Configuracao.TimeoutControleMs)
    dados := Map("janela", janela, "alvo", classNN, "valor", opcao
        , "prova", "releitura", "tentativas", resultado["tentativas"])
    return ConcluirAcaoTecnica("combo", dados
        , resultado["ok"] ? "" : "leitura_nao_casou", antes, inicio, resultado["ok"])
}

TentarEscolherOpcaoCombo(janela, classNN, opcao) {
    try ControlChooseString(opcao, classNN, janela)
    catch
        return false
    return true
}

LerCheckbox(janela, classNN) {
    try return ControlGetChecked(classNN, janela)
    catch
        return ""
}

MarcarCheckbox(janela, classNN, marcado) {
    ; Habilitado é pré-condição, não engolimento: repetir não muda um controle
    ; desabilitado e só atrasa o relatório. Já um checkbox habilitado cujo
    ; estado não mudou é exatamente o caso que o retry atende.
    inicio := A_TickCount
    antes := AntesDaAcaoTecnica(janela)
    esperado := marcado ? 1 : 0
    ; `tentativas=0` e `prova=nenhuma` na recusa: nenhuma releitura aconteceu,
    ; e a linha nao pode dizer que tentou.
    dados := Map("janela", janela, "alvo", classNN, "valor", esperado
        , "prova", "nenhuma", "tentativas", 0)
    if (CheckboxHabilitado(janela, classNN) != 1)
        return ConcluirAcaoTecnica("checkbox", dados, "controle_desabilitado"
            , antes, inicio, false)
    resultado := AplicarEConferir(
        () => TentarMarcarCheckbox(janela, classNN, marcado)
        , () => LerCheckbox(janela, classNN) = esperado
        , Configuracao.TimeoutControleMs)
    dados["prova"] := "releitura"
    dados["tentativas"] := resultado["tentativas"]
    return ConcluirAcaoTecnica("checkbox", dados
        , resultado["ok"] ? "" : "leitura_nao_casou", antes, inicio, resultado["ok"])
}

TentarMarcarCheckbox(janela, classNN, marcado) {
    try ControlSetChecked(marcado, classNN, janela)
    catch
        return false
    return true
}

ClicarNaCelula(janela, x, y) {
    ; `TrazerAFrente` só reativa quando a janela não está na frente
    ; (`janelas.ahk:6`). O `ControlClick` é endereçado à janela e não depende
    ; de foco; o que depende de foco é o `Send` que `LerCampoPorClique` faz
    ; logo depois. Na grade sintética do probe
    ; `baixa_grade`: reativar a cada célula custava ~106 ms, oito vezes por
    ; bloco na grade da Baixa, sem ganho nenhum.
    inicio := A_TickCount
    antes := AntesDaAcaoTecnica(janela)

    ; Calcula as coordenadas finais aplicando o offset
    xFinal := x + MV_CELULA_OFFSET_X
    yFinal := y + MV_CELULA_OFFSET_Y

    ; `alvo` sao as coordenadas finais, com o offset somado: e o ponto que o
    ; clique alcancou, nao o que o chamador pediu.
    dados := Map("janela", janela, "alvo", xFinal "," yFinal, "prova", "nenhuma", "foco", "falha")
    if !TrazerAFrente(janela, Configuracao.TimeoutControleMs) {
        ConcluirAcaoTecnica("clique_celula", dados, "foco_recusado", antes, inicio, false)
        throw ErroFatal(Configuracao.TextoMvGradeAtivacao, "ClicarNaCelula")
    }
    dados["foco"] := "ok"
    VerificarParada()

    try {
        ControlClick("X" xFinal " Y" yFinal, janela, , , 1, "NA")
        Sleep(Configuracao.AssentamentoTeclaMs)
    } catch Error as err {
        ConcluirAcaoTecnica("clique_celula", dados, "comando_recusado", antes, inicio, false)
        throw ErroFatal(StrReplace(Configuracao.TextoMvGradeClique, "{erro}", err.Message), "ClicarNaCelula")
    }
    ConcluirAcaoTecnica("clique_celula", dados, "", antes, inicio, true)
}

CopiarTextoSelecionado(timeoutMs) {
    ; ClipboardAll guarda todos os formatos: restaurar so o texto apagava
    ; imagem, HTML e formatos registrados que ja estavam no clipboard.
    original := ClipboardAll()
    try {
        A_Clipboard := ""
        Send("^c")
        if !ClipWait(timeoutMs / 1000)
            return ""
        return Trim(A_Clipboard)
    } finally {
        A_Clipboard := original
    }
}

LerCampoPorClique(janela, x, y, valida) {
    ClicarNaCelula(janela, x, y)
    Send("{Home}{Shift down}{End}{Shift up}")
    valor := CopiarTextoSelecionado(Configuracao.BaixaClipboardPrimeiraLeituraMs)
    if valida(valor)
        return valor
    valor := CopiarTextoSelecionado(Configuracao.BaixaClipboardSegundaLeituraMs)
    return valida(valor) ? valor : ""
}