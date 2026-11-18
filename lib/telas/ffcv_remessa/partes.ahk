; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Passos da manutencao de remessa: abrir a tela, escolher ou criar a remessa,
; configurar o popup de conta, enviar as contas, salvar e encerrar.
;
; A tela nao tem titulo proprio, entao a chegada e conferida por controle: o
; botao "Button10 - &1 - Inserir Conta" so existe no menu da manutencao de
; remessa. A raiz do modulo ja existe antes de navegar e nao confirma a chegada.

; Garantir o FFCV, abrir a manutencao de remessa e esperar ela ficar pronta.
GarantirJanelaRemessa(&assinaturaAntes) {
    janela := GarantirModulo(MV_JANELA_FFCV, "FFCV"
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])

    controlesAntes := WinGetControlsHwnd(janela).Length
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: abrindo a manutencao de remessa (Alt+l m). controles antes=" controlesAntes ".")
    if !EnviarAtalho(janela, FFCV_REMESSA_ATALHO)
        throw ErroFatal("Não consegui trazer o FFCV para frente antes do Alt+l m.", "GarantirJanelaRemessa")

    ; A contagem anterior ao atalho distingue a tela de destino da que ja
    ; estava aberta, mesmo quando o MV troca de tela antes da proxima leitura.
    EsperarTelaPronta(() => ChegadaDaTelaRemessa(janela, controlesAntes)
        , janela, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    ; Estabilizar prova que a tela parou de mudar, não que ela já está no
    ; estado de consulta: sem a faixa da lista de valores, o F7 cairia numa
    ; tela que ainda não aceita a consulta.
    if (AguardarImagem(janela, [CaminhoImagemMv("consulta")]
        , Configuracao.TimeoutTelaMs) = 0)
        throw ErroFatal("A tela de remessa não mostrou a lista de valores disponível depois de abrir."
            , "GarantirJanelaRemessa")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: tela de remessa pronta em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return janela
}

; F7 habilita a consulta; o texto que aparece e o que prova que a busca ficou
; disponivel. Sem ele o F8 consulta uma tela que nao recebeu nada.
HabilitarConsulta(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: habilitando a consulta (F7).")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_CONSULTA)
        , [CaminhoImagemMv("consulta_habilitada")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui acionar a lista de valores do convênio nem ver a consulta ficar disponível.", "HabilitarConsulta")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: consulta habilitada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

InformarConvenio(janela, convenio, competencia) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: informando convenio " convenio " e competencia " (competencia = "" ? "<vazia>" : competencia) ".")
    if !EscreverTexto(janela, FFCV_REMESSA_CAMPO_CONVENIO, convenio)
        throw ErroFatal("Não consegui escrever o convênio " convenio " na manutenção de remessa.", "InformarConvenio")

    ; A competencia e o segundo campo, e so existe quando o macro mandou uma.
    ; O campo e sempre Edit3, com ou sem competencia: ele nao sai da tabela de
    ; combinacoes porque nao muda.
    if (competencia != "") {
        if !EnviarAtalho(janela, "{Tab " FFCV_REMESSA_TABS_COMPETENCIA "}")
            throw ErroFatal("Não consegui avançar até o campo de competência.", "InformarConvenio")
        if !EscreverTexto(janela, FFCV_REMESSA_CAMPO_COMPETENCIA, competencia)
            throw ErroFatal("Não consegui escrever a competência " competencia " na manutenção de remessa.", "InformarConvenio")
    }
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: campos escritos em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

; F8 executa a consulta. A imagem esperada é a dica de lista de valores; a
; busca percorre o Client inteiro e a confirmação visual precisa ser exercitada
; na rodada no MV.
ExecutarConsulta(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: consultando (F8).")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_EXECUTA)
        , [CaminhoImagemFfcvRemessa("lista_valores")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("A consulta do convênio não deixou a lista de valores disponível.", "ExecutarConsulta")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: consulta concluida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

; A consulta tem dois desfechos legítimos, e a faixa de status mostra um ou
; outro: a lista de valores (há remessa para o filtro) ou o aviso de que nenhum
; registro foi recuperado (não há). As duas imagens são esperadas juntas porque
; são mutuamente exclusivas; esperar só a primeira mataria o fluxo no caso em que
; o roteiro manda criar a competência.
ConsultarCompetencia(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: consultando (F8) e esperando a lista de valores ou o aviso de nenhum registro.")
    if !ClicarBotao(janela, FFCV_REMESSA_TECLA_EXECUTA)
        throw ErroFatal("Não consegui acionar a consulta (F8) da competência."
            , "ConsultarCompetencia")
    indice := AguardarImagem(janela, [
        CaminhoImagemFfcvRemessa("lista_valores"),
        CaminhoImagemFfcvRemessa("consulta_sem_registros")]
        , Configuracao.TimeoutTelaMs)
    if (indice = 1) {
        Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: a consulta recuperou registro; concluida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
        return "com_registros"
    }
    if (indice = 2) {
        Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: a consulta não recuperou registro; concluida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
        return "sem_registros"
    }
    throw ErroFatal("A consulta não mostrou nem a lista de valores nem o aviso de nenhum registro."
        , "ConsultarCompetencia")
}

; O bloco seguinte da grade. A linha "Dados - Controles - Peticão Convênio" e o
; que prova que o bloco carregou.
AvancarBloco(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: avancando para o bloco de dados.")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_PROXIMO_BLOCO)
        , [CaminhoImagemFfcvRemessa("dados_controles")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui avançar para o próximo bloco da grade nem ver o bloco carregar.", "AvancarBloco")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: bloco de dados carregado em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

; Remessa que já existe: F7 no campo do número, o número, e F8. Este é o
; único campo do roteiro que não vem com ClassNN, então o texto entra por
; teclado depois que o F7 põe o cursor no campo. Os demais campos, que o roteiro
; nomeia, são escritos por ClassNN com releitura.
SelecionarRemessaExistente(janela, remessa) {
    inicio := A_TickCount
    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_CONSULTA)
        , [CaminhoImagemMv("consulta_habilitada")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui acionar a lista de valores da remessa nem ver a consulta ficar disponível.", "SelecionarRemessaExistente")
    if !EnviarTexto(janela, remessa)
        throw ErroFatal("Não consegui escrever a remessa " remessa " na manutenção de remessa.", "SelecionarRemessaExistente")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_EXECUTA)
        , [CaminhoImagemFfcvRemessa("dados_controles")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("A remessa " remessa " não carregou depois do F8.", "SelecionarRemessaExistente")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: remessa " remessa " carregada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

AcionarAberturaRemessa(janela) {
    estado := EstadoBotaoAbrirRemessa(janela)
    if (estado = "desabilitado")
        return "ja_aberta"
    if !ClicarBotaoPorTexto(janela, FFCV_REMESSA_BOTAO_ABRIR_TEXTO)
        throw ErroFatal("Não consegui acionar &4 - Abrir Remessa.", "AcionarAberturaRemessa")
    AguardarDesfechoAberturaRemessa(janela)
    return "aberta"
}

; O controle precisa existir, conservar o rótulo medido e ter estado legível.
; Qualquer outra leitura é estado desconhecido, não autorização para clicar.
EstadoBotaoAbrirRemessa(janela) {
    try {
        rotulo := ControlGetText(FFCV_REMESSA_BOTAO_ABRIR, janela)
        if (StrCompare(StrReplace(rotulo, "&")
            , StrReplace(FFCV_REMESSA_BOTAO_ABRIR_TEXTO, "&"), false) != 0)
            throw Error("rótulo inesperado: " rotulo)
        return ControlGetEnabled(FFCV_REMESSA_BOTAO_ABRIR, janela)
            ? "habilitado" : "desabilitado"
    } catch {
        throw ErroFatal("Não consegui confirmar o estado de Button4 em Abrir Remessa."
            , "EstadoBotaoAbrirRemessa")
    }
}

; Após o clique, só os dois modais medidos podem avançar o fluxo. Forms pode
; repetir; o diálogo do Sistema encerra a tela após o botão &Não.
AguardarDesfechoAberturaRemessa(janela) {
    inicio := A_TickCount
    Loop {
        VerificarParada()
        hwndForms := WinExist(MV_MODAL_FORMS)
        hwndSistema := WinExist(MV_MODAL_FECHAMENTO)
        hwndDesconhecido := ModalDesconhecidoAberturaRemessa(hwndForms, hwndSistema)
        if hwndDesconhecido
            throw ErroFatal("Modal desconhecido durante a abertura da remessa: "
                WinGetTitle("ahk_id " hwndDesconhecido) ".", "AguardarDesfechoAberturaRemessa")

        if hwndForms {
            popup := EsperarTelaPronta(() => WinExist(MV_MODAL_FORMS), MV_MODAL_FORMS
                , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
            ConfirmarBotaoAberturaRemessa("ahk_id " popup, "OK")
            continue
        }

        if hwndSistema {
            popup := EsperarTelaPronta(() => WinExist(MV_MODAL_FECHAMENTO)
                , MV_MODAL_FECHAMENTO, Configuracao.EstabilidadeTelaMs
                , Configuracao.TimeoutTelaMs)
            if (StrCompare(WinGetTitle("ahk_id " popup)
                , FFCV_REMESSA_TITULO_MODAL_ABERTURA, false) != 0)
                throw ErroFatal("O título do diálogo de abertura não corresponde ao conhecido."
                    , "AguardarDesfechoAberturaRemessa")
            ConfirmarBotaoAberturaRemessa("ahk_id " popup, "&Não")
            if !AguardarAusenciaEstavel(() => TelaRemessaPresente(janela)
                , Configuracao.AusenciaEstavelMs, Configuracao.TimeoutTelaMs)
                throw ErroFatal("A tela de remessa não saiu após o diálogo Sistema."
                    , "AguardarDesfechoAberturaRemessa")
            return true
        }

        if !TelaRemessaPresente(janela) {
            if !AguardarAusenciaEstavel(() => TelaRemessaPresente(janela)
                , Configuracao.AusenciaEstavelMs, Configuracao.TimeoutTelaMs)
                throw ErroFatal("A tela de remessa não saiu de forma estável após a abertura."
                    , "AguardarDesfechoAberturaRemessa")
            return true
        }

        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= Configuracao.TimeoutTelaMs)
            throw ErroFatal("Nenhum modal conhecido nem saída da tela após abrir a remessa."
                , "AguardarDesfechoAberturaRemessa")
        Sleep(Configuracao.PollEsperaMs)
    }
}

; Não clicar só porque existe um botão. O ClassNN, rótulo e estado habilitado
; precisam concordar com a resposta observada no FFCV.
ConfirmarBotaoAberturaRemessa(popup, rotuloEsperado) {
    try {
        rotulo := ControlGetText("Button1", popup)
        if (StrCompare(StrReplace(rotulo, "&")
            , StrReplace(rotuloEsperado, "&"), false) != 0
            || !ControlGetEnabled("Button1", popup))
            throw Error("Button1 ausente, desabilitado ou com outro rótulo.")
    } catch {
        throw ErroFatal("O modal de abertura não apresentou o Button1 esperado: "
            rotuloEsperado ".", "ConfirmarBotaoAberturaRemessa")
    }
    if !ClicarBotao(popup, "Button1")
        throw ErroFatal("Não consegui clicar no Button1 " rotuloEsperado "."
            , "ConfirmarBotaoAberturaRemessa")
    if !Aguardar(() => !WinExist(popup), Configuracao.TimeoutControleMs)
        throw ErroFatal("O modal não fechou após Button1 " rotuloEsperado "."
            , "ConfirmarBotaoAberturaRemessa")
    return true
}

; Os modais do Forms compartilham a classe do MV. Uma janela dessa classe que
; não seja um dos dois títulos conhecidos é sempre fatal e permanece intacta.
ModalDesconhecidoAberturaRemessa(hwndForms, hwndSistema) {
    try {
        for hwnd in WinGetList("ahk_exe ifrun60.EXE ahk_class ui60Modal_W32") {
            if (hwnd != hwndForms && hwnd != hwndSistema)
                return hwnd
        }
    } catch {
        throw ErroFatal("Não consegui enumerar os modais durante a abertura."
            , "ModalDesconhecidoAberturaRemessa")
    }
    hwndMensagem := WinExist(MV_MODAL_MENSAGEM)
    if (hwndMensagem && hwndMensagem != hwndForms && hwndMensagem != hwndSistema)
        return hwndMensagem
    return 0
}

; Remessa nova: F6, a data de hoje, três Tabs até o tipo, o tipo, F10.
; Quando a competência acabou de ser criada, o formulário de remessa já está na
; tela: o F6 é pulado e o que prova o formulário é a imagem `sinal`, a mesma que
; o F6 mostra.
CriarRemessaNova(janela, tipo, campos, competenciaCriada := false) {
    if competenciaCriada {
        Registrar(Configuracao.NivelRegistroEtapa, "FFCV: formulário de remessa já aberto pela competência nova; F6 pulado.")
        if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("sinal")]
            , Configuracao.TimeoutTelaMs)
            throw ErroFatal("O formulário de remessa nova não apareceu depois de avançar o bloco."
                , "CriarRemessaNova")
    } else {
        Registrar(Configuracao.NivelRegistroEtapa, "FFCV: criando remessa nova (F6).")
        if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_NOVA_REMESSA)
            , [CaminhoImagemFfcvRemessa("sinal")]
            , Configuracao.TimeoutTelaMs)
            throw ErroFatal("O formulário de remessa nova não abriu.", "CriarRemessaNova")
    }

    hoje := FormatTime(, "dd/MM/yyyy")
    if !EscreverTexto(janela, campos["data"], hoje)
        throw ErroFatal("Não consegui escrever a data de hoje (" hoje ") na remessa nova.", "CriarRemessaNova")

    if !EnviarAtalho(janela, "{Tab " FFCV_REMESSA_TABS_TIPO "}")
        throw ErroFatal("Não consegui avançar até o campo de tipo de conta.", "CriarRemessaNova")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("campo_tipo")]
        , Configuracao.TimeoutControleMs)
        throw ErroFatal("O campo de tipo de conta não ficou disponível.", "CriarRemessaNova")

    if !EscreverTexto(janela, campos["tipo"], FFCV_REMESSA_TIPO_CODIGO[tipo])
        throw ErroFatal("Não consegui escrever o tipo de conta " tipo " na remessa nova.", "CriarRemessaNova")

    ; O cabecalho da remessa com o numero e a prova de que o F10 criou ela.
    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_SALVAR)
        , [CaminhoImagemFfcvRemessa("remessa_criada")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui salvar a remessa nova nem ver o cabeçalho dela.", "CriarRemessaNova")
    Registrar(Configuracao.NivelRegistroDetalhe, "Remessa criada.")
    return true
}

; O número da remessa criada fica na célula (16,196) da grade — ou em (16,173)
; quando ela nasceu junto com a competência nova e é a primeira linha. A
; coordenada é bruta: LerCampoPorClique aplica o deslocamento de grid.
CopiarNumeroRemessa(janela, competenciaCriada := false) {
    x := competenciaCriada ? FFCV_REMESSA_CELULA_COMPETENCIA_CRIADA_X : FFCV_REMESSA_CELULA_REMESSA_X
    y := competenciaCriada ? FFCV_REMESSA_CELULA_COMPETENCIA_CRIADA_Y : FFCV_REMESSA_CELULA_REMESSA_Y
    remessa := LerCampoPorClique(janela, x, y, RemessaValida)
    if (remessa = "")
        throw ErroFatal("Não consegui ler o número da remessa criada na célula "
            x "," y ".", "CopiarNumeroRemessa")
    Registrar(Configuracao.NivelRegistroDetalhe, "Número da remessa lido: " remessa ".")
    RegistrarFato("remessa_criada", Map("remessa", remessa))
    return remessa
}

; Competencia que nao existia: o MV oferece o cadastro da fatura nova. O
; formulario reaproveita o mesmo Edit3 em cada pergunta, entao o avanco e por
; Tab e a prova de cada passo e a imagem da pergunta seguinte.
; A competencia volta vazia no primeiro campo: sem competencia a consulta mostra
; as faturas que ja existem, e se nem assim houver registro a criacao da fatura
; nova esta fora do roteiro, entao ela e fatal.
CriarCompetenciaNova(janela, convenio, competencia) {
    inicio := A_TickCount
    ; O mes por extenso e resolvido antes de tocar a tela: uma competencia com
    ; mes fora de 01..12 tem de recusar aqui, e nao depois do formulario aberto.
    mes := NomeDoMesDaCompetencia(competencia)
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: criando a competência " competencia " (fatura nova).")
    if !EnviarAtalho(janela, "{Tab " FFCV_REMESSA_TABS_COMPETENCIA "}")
        throw ErroFatal("Não consegui avançar até o campo de competência depois do aviso de nenhum registro."
            , "CriarCompetenciaNova")
    if !EscreverTexto(janela, FFCV_REMESSA_CAMPO_COMPETENCIA, "")
        throw ErroFatal("Não consegui limpar o campo de competência para abrir a fatura nova."
            , "CriarCompetenciaNova")
    if (ConsultarCompetencia(janela) = "sem_registros")
        throw ErroFatal("A consulta sem competência também não recuperou registro; a fatura nova não pode ser aberta."
            , "CriarCompetenciaNova")

    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_NOVA_REMESSA)
        , [CaminhoImagemFfcvRemessa("competencia_formulario")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("O formulário de competência nova não abriu.", "CriarCompetenciaNova")

    if !EscreverTexto(janela, FFCV_REMESSA_CAMPO_FATURA, convenio)
        throw ErroFatal("Não consegui escrever o convênio " convenio " no formulário de fatura nova."
            , "CriarCompetenciaNova")
    if !EnviarAtalho(janela, "{Tab " FFCV_REMESSA_TABS_FATURA "}")
        throw ErroFatal("Não consegui avançar até a descrição da fatura.", "CriarCompetenciaNova")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("competencia_descricao")]
        , Configuracao.TimeoutControleMs)
        throw ErroFatal("O campo de descrição da fatura não apareceu.", "CriarCompetenciaNova")

    if !EscreverTexto(janela, FFCV_REMESSA_CAMPO_FATURA, mes)
        throw ErroFatal("Não consegui escrever a descrição " mes " na fatura nova."
            , "CriarCompetenciaNova")
    if !EnviarAtalho(janela, "{Tab " FFCV_REMESSA_TABS_FATURA "}")
        throw ErroFatal("Não consegui avançar até a competência da fatura.", "CriarCompetenciaNova")
    if !AguardarImagem(janela, [CaminhoImagemFfcvRemessa("competencia_campo")]
        , Configuracao.TimeoutControleMs)
        throw ErroFatal("O campo de competência da fatura não apareceu.", "CriarCompetenciaNova")

    if !EscreverTexto(janela, FFCV_REMESSA_CAMPO_FATURA, competencia)
        throw ErroFatal("Não consegui escrever a competência " competencia " na fatura nova."
            , "CriarCompetenciaNova")

    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_SALVAR)
        , [CaminhoImagemFfcvRemessa("remessa_criada")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui salvar a competência nova nem ver a gravação dela."
            , "CriarCompetenciaNova")
    Registrar(Configuracao.NivelRegistroDetalhe, "Competência " competencia " criada em "
        ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

AbrirPopupConta(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: abrindo o popup de conta.")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_BOTAO_INSERIR)
        , [CaminhoImagemFfcvRemessa("popup_aberto")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("O popup Informações da Conta não apareceu.", "AbrirPopupConta")
    if !AguardarTelaEstavel(janela, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutControleMs)
        throw ErroFatal("O popup Informações da Conta não estabilizou.", "AbrirPopupConta")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: popup de conta aberto e estavel em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

; O dropdown do tipo de conta é o ComboBox1 e o do código de barras é o
; ComboBox2. Cada escolha é confirmada por releitura dentro de
; EscolherOpcaoCombo, porque ControlChooseString não devolve se casou.
ConfigurarPopupConta(janela, tipo) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: configurando o popup de conta (tipo " tipo ").")
    EsperarTelaPronta(() => PopupContaAberto(janela), janela
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutControleMs)
    if !EscolherOpcaoCombo(janela, FFCV_REMESSA_COMBO_BARCODE, FFCV_REMESSA_COMBO_BARCODE_TEXTO)
        throw ErroFatal("O dropdown de código de barras não ficou em "
            FFCV_REMESSA_COMBO_BARCODE_TEXTO ". Lido: "
            LerEscolhaCombo(janela, FFCV_REMESSA_COMBO_BARCODE) ".", "ConfigurarPopupConta")

    rotulo := FFCV_REMESSA_TIPO_COMBO[tipo]
    if !EscolherOpcaoCombo(janela, FFCV_REMESSA_COMBO_TIPO, rotulo)
        throw ErroFatal("O dropdown de tipo de conta não ficou em " rotulo
            ". Lido: " LerEscolhaCombo(janela, FFCV_REMESSA_COMBO_TIPO) ".", "ConfigurarPopupConta")
    ; Neste campo, repetir o clique na mesma célula é seguro enquanto o MV
    ; ainda não mostrou o campo de conta.
    if !RepetirCliqueAteImagem(janela, () => ClicarNaCelula(janela, FFCV_REMESSA_CELULA_CONTA_X, FFCV_REMESSA_CELULA_CONTA_Y)
        , [CaminhoImagemFfcvRemessa("campo_conta")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("O campo de conta não apareceu depois do clique.", "ConfigurarPopupConta")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: popup de conta configurado em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

; Uma conta: escrever no campo que cabe no estado atual, confirmar, e esperar o
; desfecho. "Campo Obrigatório" não é recusa: o Button2 foi clicado antes do
; texto chegar, então o caller reenvia a conta uma vez.
EnviarContaRemessa(janela, conta, campo) {
    if !EscreverTexto(janela, campo, conta)
        throw ErroFatal("Não consegui escrever a conta " conta " no popup de conta.", "EnviarContaRemessa")
    if !ClicarBotao(janela, FFCV_REMESSA_POPUP_CONFIRMAR) {
        if Aguardar(() => WinExist(MV_MODAL_FORMS), Configuracao.TimeoutControleMs)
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
                , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
            return Map("status", "recusada", "conta", conta
                , "motivo", ClassificarErroConta("ahk_id " modal))
        }

        ; O campo esvaziar é a prova de aceitação antes de liberar a próxima
        ; conta. A leitura é CampoVazio e não LerTexto porque LerTexto devolve
        ; "" tanto para campo vazio quanto para leitura que falhou, e aqui as
        ; duas coisas precisam ser diferentes: uma leitura que falha viraria
        ; aceitação da conta, e o macro reportaria a conta como inserida sem
        ; prova. Com CampoVazio, leitura que falha cai no ramo de "ainda não
        ; esvaziou" e a espera termina no prazo, com o ErroFatal nomeado.
        if CampoVazio(janela, campo) {
            if (campoVazioDesde = 0)
                campoVazioDesde := A_TickCount
            if (((A_TickCount - campoVazioDesde) & 0xFFFFFFFF) >= FFCV_REMESSA_CONTA_CAMPO_VAZIO_MS)
                return Map("status", "aceita", "conta", conta, "motivo", "")
        } else {
            campoVazioDesde := 0
        }

        ; A recusa pode tirar o foco do FFCV antes de o Forms ficar
        ; enumeravel. Nesse intervalo, nao chamar AguardarImagem: ela exige
        ; que a janela alvo esteja ativa. O proximo ciclo verifica o modal.
        if (WinActive(janela) && PopupContaAberto(janela)
            && (((A_TickCount - inicio) & 0xFFFFFFFF) >= FFCV_REMESSA_CONTA_PRONTO_MIN_MS)) {
            if (popupEstavelDesde = 0)
                popupEstavelDesde := A_TickCount
            if (((A_TickCount - popupEstavelDesde) & 0xFFFFFFFF) >= FFCV_REMESSA_CONTA_ESTAVEL_MS)
                return Map("status", "aceita", "conta", conta, "motivo", "")
        } else {
            popupEstavelDesde := 0
        }

        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= Configuracao.TimeoutControleMs)
            throw ErroFatal("A conta " conta " ficou em estado incerto: nem popup de recusa nem campo vazio em "
                Configuracao.TimeoutControleMs " ms.", "AguardarDesfechoConta")

        Sleep(Configuracao.PollEsperaMs)
    }
}

; O popup fecha quando a imagem some. Ausencia no primeiro instante e redraw,
; entao so conta depois de FFCV_REMESSA_AUSENCIA_POPUP_MS sem ela.
FecharPopupConta(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: fechando o popup de conta.")
    if !ClicarBotao(janela, FFCV_REMESSA_POPUP_RETORNA)
        throw ErroFatal("Não consegui acionar o Retorna do popup de conta.", "FecharPopupConta")
    if !AguardarAusenciaEstavel(() => PopupContaAberto(janela)
        , Configuracao.AusenciaEstavelMs, Configuracao.TimeoutControleMs)
        throw ErroFatal("O popup de conta continuou aberto depois de Retorna.", "FecharPopupConta")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: popup de conta fechado em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

; F10 grava. As duas imagens aceitas são o cabeçalho da remessa e a linha de
; totais da conta; o roteiro aceita qualquer uma das duas
; (Para fluxo de ffcv.txt:178).
SalvarRemessa(janela, remessa := "") {
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: salvando a remessa " (remessa = "" ? "<sem numero>" : remessa) ".")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_SALVAR), [
            CaminhoImagemFfcvRemessa("remessa_criada"),
            CaminhoImagemFfcvRemessa("conta_inserida")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("O F10 não confirmou a gravação da remessa.", "SalvarRemessa")
    Registrar(Configuracao.NivelRegistroDetalhe, "Remessa salva.")
    RegistrarFato("remessa_salva", Map("remessa", remessa))
    return true
}

; Todo fluxo de tela fecha a própria tela e deixa o módulo aberto.
; ─── A desvinculacao ──────────────────────────────────────────────────────

; Desvincular e laco, nao clique: cada "&2-Desvincular Cta" tira uma conta da
; remessa, e o roteiro clica 100 vezes sem condicao
; (Para fluxo de ffcv para desvincular.txt:97). Aqui o laco para quando a grade
; fica sem registro, e o numero do roteiro vira o limite do erro: 100 cliques
; sem esvaziar a grade nao e uma remessa grande, e o MV recusando.
DesvincularContasDaRemessa(janela, remessa := "") {
    cliques := 0
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: desvinculando as contas da remessa " (remessa = "" ? "<sem numero>" : remessa) ".")
    Loop {
        VerificarParada()
        if !ClicarBotao(janela, FFCV_REMESSA_BOTAO_DESVINCULAR)
            throw ErroFatal("Não consegui acionar Desvincular Conta no FFCV.", "DesvincularContasDaRemessa")

        cliques++
        ; ClicarBotao ativa a janela, mas o MV pode tira-la do foco entre o
        ; clique e a leitura da imagem; trazer para a frente de novo evita que a
        ; leitura falhe por foco em vez de por ausencia da imagem.
        TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        if AguardarImagem(janela, [CaminhoImagemFfcvRemessa("consulta_sem_registros")]
            , 0) {
            Registrar(Configuracao.NivelRegistroDetalhe, cliques " conta(s) desvinculada(s).")
            RegistrarFato("contas_desvinculadas", Map(
                "remessa", remessa,
                "quantidade", cliques
            ))
            return cliques
        }

        if (cliques >= FFCV_REMESSA_DESVINCULAR_TETO)
            throw ErroFatal("A remessa ainda tinha contas depois de "
                FFCV_REMESSA_DESVINCULAR_TETO " cliques em Desvincular Conta.",
                "DesvincularContasDaRemessa")
    }
}

; Apos o laco a tela esta no bloco das contas; o bloco anterior e o da remessa,
; que e o que o Del apaga (Para fluxo de ffcv para desvincular.txt:99-100).
VoltarAoBlocoDaRemessa(janela) {
    inicio := A_TickCount
    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_BLOCO_ANTERIOR)
        , [CaminhoImagemFfcvRemessa("dados_controles")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("O bloco da remessa não carregou depois do bloco anterior.",
            "VoltarAoBlocoDaRemessa")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: bloco da remessa carregado em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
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
ExcluirRemessaVazia(janela, remessa := "") {
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: excluindo a remessa vazia.")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, FFCV_REMESSA_TECLA_EXCLUIR)
        , [CaminhoImagemFfcvRemessa("sinal")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("A exclusão da remessa vazia não foi confirmada pela imagem esperada.",
            "ExcluirRemessaVazia")
    Registrar(Configuracao.NivelRegistroDetalhe, "Remessa excluída.")
    RegistrarFato("remessa_excluida", Map("remessa", remessa))
    return true
}

; Todo fluxo de tela fecha a propria tela e deixa o módulo aberto.
FecharTelaRemessa(janela, assinaturaAntes) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: fechando a tela de manutencao de remessa.")
    resultado := FecharTelaDoMv(janela, FFCV_REMESSA_BOTAO_FECHAR, assinaturaAntes
        , "Manutenção de Remessa", "FecharTelaRemessa")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: tela fechada; FFCV restaurado em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return resultado
}

; Remessa informada: seleciona e devolve o mesmo numero, sem le-lo da tela.
; Vazia: o F6 cria uma remessa nova e o numero dela e lido da grade. Copiar o
; numero sem criar devolveria uma remessa que ja existia, e as contas entrariam
; nela.
SelecionarOuCriarRemessa(janela, remessa, tipo, campos) {
    if (remessa != "") {
        SelecionarRemessaExistente(janela, remessa)
        return remessa
    }
    CriarRemessaNova(janela, tipo, campos)
    return CopiarNumeroRemessa(janela)
}

; Dois caminhos, uma saida: o numero da remessa. Quando o macro mandou o numero,
; ele volta sem ser lido da tela — quem chamou ja o conhece.
;
; A competencia informada muda o caminho: a consulta pode nao recuperar registro,
; e ai a competencia e criada antes da remessa. A remessa que nasce junto com a
; competencia nova e a primeira da grade, e a tela diz que a criou para o macro
; avisar que a remessa pedida nao foi usada.
PrepararRemessa(janela, convenio, competencia, remessa, tipo, campos) {
    HabilitarConsulta(janela)
    InformarConvenio(janela, convenio, competencia)

    if (competencia = "") {
        ExecutarConsulta(janela)
        AvancarBloco(janela)
        return Map("remessa", SelecionarOuCriarRemessa(janela, remessa, tipo, campos)
            , "competencia_criada", false)
    }

    if (ConsultarCompetencia(janela) = "com_registros") {
        AvancarBloco(janela)
        return Map("remessa", SelecionarOuCriarRemessa(janela, remessa, tipo, campos)
            , "competencia_criada", false)
    }

    CriarCompetenciaNova(janela, convenio, competencia)
    AvancarBloco(janela)
    CriarRemessaNova(janela, tipo, campos, true)
    return Map("remessa", CopiarNumeroRemessa(janela, true), "competencia_criada", true)
}

; O popup de conta fica aberto durante o lote: reabrir por conta custaria um
; clique e um carregamento, e o roteiro tambem mantem o popup.
InserirContas(janela, contas, campo, tipo) {
    AbrirPopupConta(janela)
    ConfigurarPopupConta(janela, tipo)

    aceitas := []
    recusadas := []
    for conta in contas {
        inicioConta := A_TickCount
        desfecho := InserirContaComReenvio(janela, conta, campo)
        if (desfecho["status"] = "aceita") {
            aceitas.Push(conta)
            Registrar(Configuracao.NivelRegistroDetalhe, "Conta " conta " inserida na remessa.")
            Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: conta " conta " aceita em "
                ((A_TickCount - inicioConta) & 0xFFFFFFFF) " ms; reenvios=" desfecho["reenvios"] ".")
            continue
        }
        recusadas.Push(Map("conta", conta, "motivo", desfecho["motivo"]))
        Registrar(Configuracao.NivelRegistroDetalhe, "Conta " conta " recusada pela tela: " desfecho["motivo"] ".")
        Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: conta " conta " recusada em "
            ((A_TickCount - inicioConta) & 0xFFFFFFFF) " ms; reenvios=" desfecho["reenvios"] ".")
    }

    return Map("aceitas", aceitas, "recusadas", recusadas)
}

; "Campo Obrigatorio - Preencha o Campo Conta" nao e recusa do MV: o Button2 foi
; clicado antes do texto chegar. O roteiro fecha o popup e reenvia a conta
; (Para fluxo de ffcv.txt:160). Estourado o reenvio o lote para, porque nesse
; ponto nenhuma conta entrou na remessa e seguir adiante entregaria remessa
; incompleta sem ninguem ver.
InserirContaComReenvio(janela, conta, campo) {
    reenvios := 0
    Loop {
        VerificarParada()
        desfecho := EnviarContaRemessa(janela, conta, campo)
        if (desfecho["status"] = "aceita") {
            desfecho["reenvios"] := reenvios
            return desfecho
        }

        FecharRecusaDaConta()
        RestaurarFocoRemessaFFCV(janela)

        if (desfecho["motivo"] != "campo_vazio") {
            desfecho["reenvios"] := reenvios
            return desfecho
        }
        if (reenvios >= FFCV_REMESSA_REENVIO_CAMPO_VAZIO)
            throw ErroFatal("A conta " conta " esvaziou o campo sem ser aceita "
                FFCV_REMESSA_REENVIO_CAMPO_VAZIO " vez(es).", "InserirContaComReenvio")

        reenvios++
    }
}

FecharRecusaDaConta() {
    if !ModalAberto()
        return true
    ; O modal da recusa precisa aparecer, receber foco e estabilizar antes do
    ; OK: clicar assim que WinExist acha a janela pode mandar o clique contra
    ; um popup que ainda nao pintou.
    EsperarTelaPronta(() => ModalAberto(), MV_MODAL_FORMS
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutControleMs)
    if !ClicarBotaoPorTexto(MV_MODAL_FORMS, MV_MODAL_BOTAO_OK)
        throw ErroFatal("Não consegui clicar no OK da recusa de conta.", "FecharRecusaDaConta")
    if !Aguardar(() => !ModalAberto(), Configuracao.TimeoutControleMs)
        throw ErroFatal("A recusa de conta não fechou.", "FecharRecusaDaConta")
    return true
}

; Imprimir e o unico desfecho desta tela. O botao "Entregar Rem." nao e
; clicado e o fluxo de fechamento de remessa nao e chamado, entao as duas
; datas nao entram na entrada.
;
; O relatorio de atendimentos e o unico motivo para a tela abrir outra: o
; botao e acionado aqui porque o fluxo de impressao nao abre a tela, e o
; conteudo e dele.
ImprimirRelatorioDaRemessa(janela, imprimir) {
    if !imprimir
        return Map("confirmada", false, "eventos", [])

    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: imprimindo o relatorio de atendimentos.")
    if !ClicarBotao(janela, FFCV_REMESSA_BOTAO_RELATORIO)
        throw ErroFatal("Não consegui abrir o relatório de atendimentos.", "ImprimirRelatorioDaRemessa")
    return ImprimirRelatorioAtendimentos()
}

; A volta da tela e esperada depois de duas coisas que tiram a manutencao de
; remessa do foco: o popup de conta e o relatorio de atendimentos. A prova e a
; assinatura, e nao um botao: o Button10 continua la o tempo todo, entao esperar
; por ele passaria no primeiro instante e o F10 ou o W329 iria para a janela
; errada. O passo traz a tela para a frente e espera estabilizar, que e o que o
; F10 e o fechamento precisam.
VoltarParaTelaRemessa(janela, assinatura, criterioDeFora := "") {
    inicio := A_TickCount
    EsperarTelaVoltar(janela, criterioDeFora
        , () => TelaRemessaVoltou(janela, assinatura)
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: tela da remessa de volta e assinatura conferida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}
