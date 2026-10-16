; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Passos da manutencao de remessa: abrir a tela, escolher ou criar a remessa,
; configurar o popup de conta, enviar as contas, salvar e encerrar.
;
; A tela nao tem titulo proprio, entao a chegada e conferida por controle: o
; botao "Button10 - &1 - Inserir Conta" so existe no menu da manutencao de
; remessa. Nao se usa a espera por titulo da V2 porque MV_WIN_FFCV_REMESSA
; (mv_session.ahk:33) casa a raiz do modulo, que ja existe antes de navegar.

; Garantir o FFCV, abrir a manutencao de remessa e esperar ela ficar pronta.
GarantirJanelaRemessa() {
    janela := GarantirModulo(MV_JANELA_FFCV, "FFCV"
        , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)

    controlesAntes := WinGetControlsHwnd(janela).Length
    if !EnviarAtalho(janela, FFCV_REMESSA_ATALHO)
        throw ErroFatal("Não consegui trazer o FFCV para frente antes do Alt+l m.", "GarantirJanelaRemessa")

    ; A contagem anterior ao atalho distingue a tela de destino da que ja
    ; estava aberta, mesmo quando o MV troca de tela antes da proxima leitura.
    EsperarTelaPronta(() => ChegadaDaTelaRemessa(janela, controlesAntes)
        , janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    return janela
}

; Fica em funcao propria para ser provada sem o MV: dentro de
; GarantirJanelaRemessa ela so roda com o FFCV aberto, e um defeito nela passava
; pelo gate inteiro.
ChegadaDaTelaRemessa(janela, controlesAntes) {
    return TelaRemessaPresente(janela)
        && (WinGetControlsHwnd(janela).Length != controlesAntes)
}

; F7 habilita a consulta; o texto que aparece e o que prova que a busca ficou
; disponivel. Sem ele o F8 consulta uma tela que nao recebeu nada.
HabilitarConsulta(janela) {
    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_CONSULTA)
        throw ErroFatal("Não consegui acionar a lista de valores do convênio.", "HabilitarConsulta")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("consulta_habilitada")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("O FFCV não informou que a consulta ficou disponível.", "HabilitarConsulta")
    return true
}

InformarConvenio(janela, convenio, competencia) {
    if !EscreverTexto(janela, FFCV_REMESSA_CAMPO_CONVENIO, convenio)
        throw ErroFatal("Não consegui escrever o convênio " convenio " na manutenção de remessa.", "InformarConvenio")

    ; A competencia e o segundo campo, e so existe quando o macro mandou uma.
    ; O campo e sempre Edit3, com ou sem competencia: ele nao sai da tabela de
    ; combinacoes porque nao muda.
    if (competencia = "")
        return true
    if !EnviarAtalho(janela, "{Tab " FFCV_REMESSA_TABS_COMPETENCIA "}")
        throw ErroFatal("Não consegui avançar até o campo de competência.", "InformarConvenio")
    if !EscreverTexto(janela, FFCV_REMESSA_CAMPO_COMPETENCIA, competencia)
        throw ErroFatal("Não consegui escrever a competência " competencia " na manutenção de remessa.", "InformarConvenio")
    return true
}

; F8 executa a consulta. A imagem esperada é a dica de lista de valores, e ela
; e um recorte curto: casa dentro de mais de uma linha de status, entao pode
; passar no primeiro instante. Confirmar isso e parte da rodada no MV.
ExecutarConsulta(janela) {
    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_EXECUTA)
        throw ErroFatal("Não consegui executar a consulta do convênio.", "ExecutarConsulta")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("lista_valores")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("A consulta do convênio não deixou a lista de valores disponível.", "ExecutarConsulta")
    return true
}

; O bloco seguinte da grade. A linha "Dados - Controles - Peticão Convênio" e o
; que prova que o bloco carregou.
AvancarBloco(janela) {
    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_PROXIMO_BLOCO)
        throw ErroFatal("Não consegui avançar para o próximo bloco da grade.", "AvancarBloco")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("dados_controles")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("O próximo bloco da grade não carregou.", "AvancarBloco")
    return true
}

; Remessa que já existe: F7 no campo do número, o número, e F8. Este é o
; único campo do roteiro que não vem com ClassNN, então o texto entra por
; teclado depois que o F7 põe o cursor no campo — que é o caminho que a V2
; validou (remessa_protocolo.ahk:770-777). Os demais campos, que o roteiro
; nomeia, são escritos por ClassNN com releitura.
SelecionarRemessaExistente(janela, remessa) {
    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_CONSULTA)
        throw ErroFatal("Não consegui acionar a lista de valores da remessa.", "SelecionarRemessaExistente")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("consulta_habilitada")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("O FFCV não informou que a consulta da remessa ficou disponível.", "SelecionarRemessaExistente")
    if !EnviarTexto(janela, remessa)
        throw ErroFatal("Não consegui escrever a remessa " remessa " na manutenção de remessa.", "SelecionarRemessaExistente")
    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_EXECUTA)
        throw ErroFatal("Não consegui confirmar a remessa " remessa ".", "SelecionarRemessaExistente")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("dados_controles")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("A remessa " remessa " não carregou depois do F8.", "SelecionarRemessaExistente")
    return true
}

; Remessa nova: F6, a data de hoje, três Tabs até o tipo, o tipo, F10.
CriarRemessaNova(janela, tipo, campos) {
    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_NOVA_REMESSA)
        throw ErroFatal("Não consegui acionar a criação de remessa nova.", "CriarRemessaNova")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("dados_controles")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("O formulário de remessa nova não abriu.", "CriarRemessaNova")

    hoje := FormatTime(, "dd/MM/yyyy")
    if !EscreverTexto(janela, campos["data"], hoje)
        throw ErroFatal("Não consegui escrever a data de hoje (" hoje ") na remessa nova.", "CriarRemessaNova")

    if !EnviarAtalho(janela, "{Tab " FFCV_REMESSA_TABS_TIPO "}")
        throw ErroFatal("Não consegui avançar até o campo de tipo de conta.", "CriarRemessaNova")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("campo_tipo")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutControle)
        throw ErroFatal("O campo de tipo de conta não ficou disponível.", "CriarRemessaNova")

    if !EscreverTexto(janela, campos["tipo"], FFCV_REMESSA_TIPO_CODIGO[tipo])
        throw ErroFatal("Não consegui escrever o tipo de conta " tipo " na remessa nova.", "CriarRemessaNova")

    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_SALVAR)
        throw ErroFatal("Não consegui salvar a remessa nova.", "CriarRemessaNova")
    ; O cabecalho da remessa com o numero e a prova de que o F10 criou ela.
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("remessa_criada")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("O F10 não criou a remessa nova.", "CriarRemessaNova")
    return true
}

; O número da remessa criada fica na célula (16,196) da grade. A coordenada é
; bruta: LerCampoPorClique aplica o mesmo deslocamento de grid que a V2 aplicava
; no clique (remessa_protocolo.ahk:689).
CopiarNumeroRemessa(janela) {
    remessa := LerCampoPorClique(janela, FFCV_REMESSA_CELULA_REMESSA_X
        , FFCV_REMESSA_CELULA_REMESSA_Y, RemessaValida)
    if (remessa = "")
        throw ErroFatal("Não consegui ler o número da remessa criada na célula "
            FFCV_REMESSA_CELULA_REMESSA_X "," FFCV_REMESSA_CELULA_REMESSA_Y ".", "CopiarNumeroRemessa")
    return remessa
}

; O popup "Informações da Conta" é embarcado na tela do FFCV e não tem janela
; própria. O estado é identificado pelo ClassNN deslocado do botão do menu.
PopupContaAberto(janela) {
    try return StrCompare(ControlGetText(FFCV_REMESSA_BOTAO_INSERIR_POPUP, janela)
        , FFCV_REMESSA_BOTAO_INSERIR_TEXTO, false) = 0
    catch
        return false
}

PopupContaTemControles(janela) {
    for classNN in [FFCV_REMESSA_COMBO_BARCODE, FFCV_REMESSA_COMBO_TIPO,
        FFCV_REMESSA_POPUP_CONFIRMAR, FFCV_REMESSA_POPUP_RETORNA] {
        try ControlGetHwnd(classNN, janela)
        catch
            return false
    }
    return true
}

; O ClassNN do menu também muda com o popup; o rótulo identifica a tela nos
; dois estados sem depender do índice atribuído pelo MV.
TelaRemessaPresente(janela) {
    for classNN in [FFCV_REMESSA_BOTAO_SENTINELA, FFCV_REMESSA_BOTAO_INSERIR_POPUP] {
        try {
            if (StrCompare(ControlGetText(classNN, janela)
                , FFCV_REMESSA_BOTAO_INSERIR_TEXTO, false) = 0)
                return true
        } catch {
            continue
        }
    }
    return false
}

; A volta da tela depois do relatorio. Fica em funcao propria para ser provada:
; e a mesma razao de ChegadaDaTelaRemessa, so que aqui a prova e a assinatura
; e nao um botao.
TelaRemessaVoltou(janela, assinatura) {
    return AssinaturasIguais(
        AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"]), assinatura)
}

AbrirPopupConta(janela) {
    if !ClicarBotao(janela, FFCV_REMESSA_BOTAO_INSERIR)
        throw ErroFatal("Não consegui acionar Inserir Conta no FFCV.", "AbrirPopupConta")
    if !Aguardar(() => PopupContaAberto(janela), Configuracao.TimeoutTela)
        throw ErroFatal("O popup Informações da Conta não apareceu.", "AbrirPopupConta")
    if !AguardarTelaEstavel(janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutControle)
        throw ErroFatal("O popup Informações da Conta não estabilizou.", "AbrirPopupConta")
    return true
}

; O dropdown do tipo de conta é o ComboBox1 e o do código de barras é o
; ComboBox2. Cada escolha é confirmada por releitura, porque ControlChooseString
; não devolve se casou.
; ControlChooseString não é síncrono: a releitura no mesmo instante devolve o
; valor anterior. A confirmação espera, pelo mesmo motivo de MarcarCheckbox
; (controles.ahk:120-121).
ConfirmarEscolhaCombo(janela, classNN, esperado) {
    return Aguardar(() => StrCompare(LerEscolhaCombo(janela, classNN), esperado, "On") = 0
        , Configuracao.TimeoutControle, Configuracao.PollControle)
}

ConfigurarPopupConta(janela, tipo) {
    EsperarTelaPronta(() => PopupContaAberto(janela), janela
        , Configuracao.EstabilidadeTela, Configuracao.TimeoutControle)
    if !EscolherOpcaoCombo(janela, FFCV_REMESSA_COMBO_BARCODE, FFCV_REMESSA_COMBO_BARCODE_TEXTO)
        throw ErroFatal("O popup de conta recusou a opção " FFCV_REMESSA_COMBO_BARCODE_TEXTO ".", "ConfigurarPopupConta")
    if !ConfirmarEscolhaCombo(janela, FFCV_REMESSA_COMBO_BARCODE, FFCV_REMESSA_COMBO_BARCODE_TEXTO)
        throw ErroFatal("O dropdown de código de barras ficou em "
            LerEscolhaCombo(janela, FFCV_REMESSA_COMBO_BARCODE) ".", "ConfigurarPopupConta")

    rotulo := FFCV_REMESSA_TIPO_COMBO[tipo]
    if !EscolherOpcaoCombo(janela, FFCV_REMESSA_COMBO_TIPO, rotulo)
        throw ErroFatal("O popup de conta recusou a opção " rotulo " do tipo de conta.", "ConfigurarPopupConta")
    if !ConfirmarEscolhaCombo(janela, FFCV_REMESSA_COMBO_TIPO, rotulo)
        throw ErroFatal("O dropdown de tipo de conta ficou em "
            LerEscolhaCombo(janela, FFCV_REMESSA_COMBO_TIPO) ".", "ConfigurarPopupConta")
    Sleep(FFCV_REMESSA_ASSENTAMENTO_DROPDOWN_MS)
    ; Um Shift+Tab leva o foco do dropdown do tipo para o campo de conta. A
    ; coordenada (350,154) que fazia esse papel dependia do offset da grade e
    ; quebrava se o MV mudasse a posicao; o teclado nao depende de geometria.
    if !EnviarAtalho(janela, "+{Tab}")
        throw ErroFatal("Não consegui trazer o popup de conta para frente antes do Shift+Tab.", "ConfigurarPopupConta")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("campo_conta")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("O campo de conta não apareceu depois do Shift+Tab.", "ConfigurarPopupConta")
    return true
}

; Uma conta: escrever no campo que cabe no estado atual, confirmar, e esperar o
; desfecho. "Campo Obrigatório" não é recusa: o Button2 foi clicado antes do
; texto chegar, então o caller reenvia a conta uma vez.
EnviarContaRemessa(janela, conta, campo) {
    if !EscreverTexto(janela, campo, conta)
        throw ErroFatal("Não consegui escrever a conta " conta " no popup de conta.", "EnviarContaRemessa")
    if !ClicarBotao(janela, FFCV_REMESSA_POPUP_CONFIRMAR) {
        if Aguardar(() => WinExist(MV_MODAL_FORMS), Configuracao.TimeoutControle)
            return AguardarDesfechoConta(janela, conta, campo)
        throw ErroFatal("Não consegui confirmar a conta " conta " no popup de conta.", "EnviarContaRemessa")
    }
    return AguardarDesfechoConta(janela, conta, campo)
}

; O desfecho tem duas saídas: o popup de recusa, que é classificado, ou o campo
; da conta esvaziado, que é a prova de que o MV aceitou. Sem modal e sem campo
; vazio é estado incerto e mata o lote.
;
; A espera só aceita o popup aberto depois de FFCV_REMESSA_CONTA_PRONTO_MIN_MS:
; logo depois do clique o popup continua ali, e sem esse piso a espera passaria
; no primeiro instante e toda conta contaria como aceita.
AguardarDesfechoConta(janela, conta, campo) {
    inicio := A_TickCount
    campoVazioDesde := 0
    popupEstavelDesde := 0
    Loop {
        VerificarParada()

        if WinExist(MV_MODAL_FORMS) {
            modal := EsperarTelaPronta(() => WinExist(MV_MODAL_FORMS), MV_MODAL_FORMS
                , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
            return Map("status", "recusada", "conta", conta
                , "motivo", ClassificarErroConta("ahk_id " modal))
        }

        ; O campo esvaziar é a prova de aceitação: é o que a V2 media antes de
        ; liberar a próxima conta (remessa_protocolo.ahk:1200-1208).
        if (LerTexto(janela, campo) = "") {
            if (campoVazioDesde = 0)
                campoVazioDesde := A_TickCount
            if (A_TickCount - campoVazioDesde >= FFCV_REMESSA_CONTA_CAMPO_VAZIO_MS)
                return Map("status", "aceita", "conta", conta, "motivo", "")
        } else {
            campoVazioDesde := 0
        }

        if (PopupContaAberto(janela)
            && (A_TickCount - inicio >= FFCV_REMESSA_CONTA_PRONTO_MIN_MS)) {
            if (popupEstavelDesde = 0)
                popupEstavelDesde := A_TickCount
            if (A_TickCount - popupEstavelDesde >= FFCV_REMESSA_CONTA_ESTAVEL_MS)
                return Map("status", "aceita", "conta", conta, "motivo", "")
        } else {
            popupEstavelDesde := 0
        }

        if (A_TickCount - inicio >= Configuracao.TimeoutControle)
            throw ErroFatal("A conta " conta " ficou em estado incerto: nem popup de recusa nem campo vazio em "
                Configuracao.TimeoutControle " ms.", "AguardarDesfechoConta")

        Sleep(Configuracao.PollEspera)
    }
}

; O popup fecha quando os quatro controles somem. Ausencia no primeiro instante
; e redraw, entao so conta depois de FFCV_REMESSA_AUSENCIA_POPUP_MS sem eles.
FecharPopupConta(janela) {
    if !ClicarBotao(janela, FFCV_REMESSA_POPUP_RETORNA)
        throw ErroFatal("Não consegui fechar o popup de conta com Retorna.", "FecharPopupConta")

    inicio := A_TickCount
    ausenciaDesde := 0
    Loop {
        VerificarParada()
        if PopupContaAberto(janela) {
            ausenciaDesde := 0
        } else {
            if !ausenciaDesde
                ausenciaDesde := A_TickCount
            if (A_TickCount - ausenciaDesde >= FFCV_REMESSA_AUSENCIA_POPUP_MS)
                return true
        }

        if (A_TickCount - inicio >= Configuracao.TimeoutControle)
            throw ErroFatal("O popup de conta continuou aberto depois de Retorna.", "FecharPopupConta")
        Sleep(Configuracao.PollEspera)
    }
}

; F10 grava. As duas imagens aceitas são o cabeçalho da remessa e a linha de
; totais da conta; o roteiro aceita qualquer uma das duas
; (Para fluxo de ffcv.txt:178).
SalvarRemessa(janela) {
    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_SALVAR)
        throw ErroFatal("Não consegui salvar a remessa com F10.", "SalvarRemessa")
    if !AguardarImagem(janela, [
            CaminhoImagemFfcvRemessa("remessa_criada"),
            CaminhoImagemFfcvRemessa("conta_inserida")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("O F10 não confirmou a gravação da remessa.", "SalvarRemessa")
    return true
}

; Todo fluxo de tela fecha a própria tela e deixa o módulo aberto (1.3).
; ─── A desvinculacao ──────────────────────────────────────────────────────

; Desvincular e laco, nao clique: cada "&2-Desvincular Cta" tira uma conta da
; remessa, e o roteiro clica 100 vezes sem condicao
; (Para fluxo de ffcv para desvincular.txt:97). Aqui o laco para quando a grade
; fica sem registro, e o numero do roteiro vira o limite do erro: 100 cliques
; sem esvaziar a grade nao e uma remessa grande, e o MV recusando.
DesvincularContasDaRemessa(janela) {
    cliques := 0
    Loop {
        if !ClicarBotao(janela, FFCV_REMESSA_BOTAO_DESVINCULAR)
            throw ErroFatal("Não consegui acionar Desvincular Conta no FFCV.", "DesvincularContasDaRemessa")

        cliques++
        if ConsultaSemRegistrosEstavel(janela)
            return cliques

        if (cliques >= FFCV_REMESSA_DESVINCULAR_TETO)
            throw ErroFatal("A remessa ainda tinha contas depois de "
                FFCV_REMESSA_DESVINCULAR_TETO " cliques em Desvincular Conta.",
                "DesvincularContasDaRemessa")
    }
}

; Aqui a prova e presenca, e nao ausencia como nos outros pontos da tela: quem
; tem de ficar vazia e a grade, e o texto "A consulta fez com que nenhum
; registro fosse recuperado" aparece no redraw e some. Ler na primeira vez seria
; aceitar o fim antes da hora, e o passo seguinte apaga a remessa: conta que
; sobrou nessa corrida e conta perdida.
;
; A leitura e limitada a uma janela de estabilidade e devolve verdadeiro ou
; falso. Um laco interno sem fim seria mais bonito de escrever e impossivel de
; limitar por fora: o teto do laco de cima nunca seria alcancado, e uma grade
; que nunca esvazia passaria a ser espera eterna em vez de erro.
ConsultaSemRegistrosEstavel(janela) {
    caminho := CaminhoImagemFfcvRemessa("consulta_sem_registros")
    inicio := A_TickCount
    while (A_TickCount - inicio < Configuracao.EstabilidadeTela) {
        if !AguardarImagem(janela, [caminho], FFCV_REMESSA_IMG_AREA, 0)
            return false
        Sleep(Configuracao.PollImagem)
    }
    return true
}

; Apos o laco a tela esta no bloco das contas; o bloco anterior e o da remessa,
; que e o que o Del apaga (Para fluxo de ffcv para desvincular.txt:99-100).
VoltarAoBlocoDaRemessa(janela) {
    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_BLOCO_ANTERIOR)
        throw ErroFatal("Não consegui voltar ao bloco da remessa.", "VoltarAoBlocoDaRemessa")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("dados_controles")]
        , FFCV_REMESSA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("O bloco da remessa não carregou depois do bloco anterior.",
            "VoltarAoBlocoDaRemessa")
    return true
}

; O Del apaga a remessa, e e por isso que o laco acima precisa ter certeza de
; que a grade ficou vazia: apagar aqui uma remessa que ainda tem conta e perda
; de dado, nao erro de tela.
;
; O roteiro nao mediu imagem propria para o Del e sugere esperar a mesma linha
; "Dados - Controles" que ja esta na tela (Para fluxo de ffcv para desvincular
; .txt:102), que passaria no primeiro instante sem provar nada. O que sobra e
; esperar a tela estabilizar depois do clique; a exclusao em si fica sem prova
; automatica e depende da rodada no MV.
ExcluirRemessaVazia(janela) {
    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_EXCLUIR)
        throw ErroFatal("Não consegui excluir a remessa vazia.", "ExcluirRemessaVazia")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("remessa_excluida")]
        , FFCV_REMESSA_EXCLUSAO_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("A exclusão da remessa vazia não foi confirmada pela imagem esperada.",
            "ExcluirRemessaVazia")
    return true
}

; Todo fluxo de tela fecha a propria tela e deixa o módulo aberto (1.3).
FecharTelaRemessa(janela) {
    if !ClicarBotao(janela, FFCV_REMESSA_BOTAO_FECHAR)
        throw ErroFatal("Não consegui fechar a tela de manutenção de remessa.", "FecharTelaRemessa")
    if !Aguardar(() => !TelaRemessaPresente(janela), Configuracao.TimeoutTela)
        throw ErroFatal("A tela de manutenção de remessa não fechou.", "FecharTelaRemessa")
    return true
}