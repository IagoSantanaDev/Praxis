#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================================
; Constantes
; ============================================================================

class Cfg {
    static Modulo := "Faturamento ahk_exe ifrun60.EXE"
    static ModalRelatorios := "Relatórios Personalizado ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
    static Preview := "Visualizando Impressão ahk_class TppPrintPreview ahk_exe EXECUTOR.EXE"
    static DialogoImprimir := "Imprimir ahk_class TppPrintDialog ahk_exe EXECUTOR.EXE"
    static DialogoSalvar := "Salvar Saída de Impressão como ahk_class #32770 ahk_exe EXECUTOR.EXE"
    static DialogoProcurar := "Procurar ahk_class TppAutoSearchDialog ahk_exe EXECUTOR.EXE"

    static IndiceContasParciais := 131
    static IndiceAltas := 133
    static RotuloContasParciais := "Monitor de Contas Parciais"
    static RotuloAltas := "PAC ALTAS POR CONVENIO"
    static ImpressoraPdf := "Microsoft Print to PDF"
    static Pdf := A_MyDocuments "\Contas Parciais.pdf"
    static PdfAltas := A_MyDocuments "\Pacientes Altas.pdf"
    static Log := A_MyDocuments "\protocolo.txt"

    static TempoTela := 180000
    static Estabilidade := 300
    static TempoControle := 60000
    static Poll := 50
    static PollControle := 50
    static VerificacaoControle := 500
    static AssentamentoTecla := 50
    static AtalhoRelatorios := "{Alt down}e{Alt up}{Enter}{Enter}"

    static CliqueImprimirX := 13
    static CliqueImprimirY := 15
    static CliqueAdicionarX := 270
    static CliqueAdicionarY := 138

    static MinimoDigitosCodigo := 3
    static LimiteDeCelula := -1000
    static ToleranciaLinha := 6
    static NomeDocumento := "Contas Parciais"
    static NomeDocumentoAltas := "Pacientes Altas"
}

class Layout {
    static LinhasPorPagina := 48
    static BordaEsquerda := 24
    static BordaDireita := 740
    static Folga := 6
    static LarguraMinimaTexto := 60
    static PxTitulo := 16.0006
    static PxCabecalho := 13.2805
    static PxLinha := 10.7204
    static LogoX := 30.4
    static LogoY := 34.56
    static LogoLargura := 76
    static LogoAltura := 60.96
    static TituloX := 112
    static TituloY := [43.84, 64.8, 85.92]
    static PaginaX := 601
    static PaginaY := 37.3
    static EmitidoRotuloX := 534
    static EmitidoValorX := 616
    static EmitidoY := 68.3
    static ColunasY := 130.9
    static PrimeiraLinhaY := 147.84
    static PassoLinha := 20
    static SeparadorDeslocamento := 2.08
    static SeparadorPeso := 0.5
    static CorSeparador := 0xC0C0C0
    static Colunas := [
        {campo: "dias", titulo: "Dias", numerica: true},
        {campo: "cod", titulo: "Cod.", numerica: true},
        {campo: "nome", titulo: "Nome_Convênio", numerica: false},
        {campo: "atend", titulo: "Atendimento", numerica: true},
        {campo: "conta", titulo: "Conta", numerica: true},
        {campo: "dt", titulo: "Dt_Inicio", numerica: true},
        {campo: "valor", titulo: "Valor", numerica: true},
        {campo: "unidade", titulo: "Unidade", numerica: false}
    ]
    static AltasPxLinha := 7.2004
    static AltasPxColuna := 8.2004
    ; O relatório de Altas grava a mesma coluna em posições fixas do PDF; x é o início do run.
    static AltasColunas := [
        {campo: "convenio", titulo: "Convênio", fixa: false, x: 24},
        {campo: "atend", titulo: "Atendimento", fixa: true, x: 148.8},
        {campo: "carteira", titulo: "Carteira", fixa: true, x: 195.04},
        {campo: "cdPac", titulo: "CD.PAC", fixa: true, x: 295.04},
        {campo: "paciente", titulo: "Paciente", fixa: false, x: 348.96},
        {campo: "idade", titulo: "Idade", fixa: true, x: 517.92},
        {campo: "dtIntern", titulo: "DT.Intern.", fixa: true, x: 576},
        {campo: "dtAlta", titulo: "DT.Alta", fixa: true, x: 630.88},
        {campo: "motivo", titulo: "Motivo", fixa: false, x: 711.04},
        {campo: "senha", titulo: "Senha", fixa: true, x: 804.96},
        {campo: "enf", titulo: "ENF", fixa: true, x: 860},
        {campo: "leito", titulo: "Leito", fixa: true, x: 924},
        {campo: "especialidade", titulo: "Especialidade", fixa: false, x: 1008.96}
    ]
}

class Estado {
    static Parar := false
    static Etapa := 0
    static LogPronto := false
    static LogHandle := 0
    static GdiplusToken := 0
    static JanelaPrincipal := 0
    static CamposData := Map()
    static CalendarioPopup := 0
    static Calendario := 0
    static DataAtiva := 0
}

class ErroFatal extends Error {
}

class ParadaSolicitada extends Error {
}

; Um único arquivo aberto mantém a gravação imediata (Read(0) descarrega o buffer).
RegistrarOcorrencia(tipo, mensagem) {
    if !Estado.LogPronto || !IsObject(Estado.LogHandle)
        return false
    etapa := ""
    if IsObject(Estado.Etapa) {
        try etapa := Estado.Etapa.Value
    }
    linha := FormatTime(A_Now, "yyyy-MM-dd HH:mm:ss") " | " tipo " | " etapa " | " mensagem
    try {
        Estado.LogHandle.WriteLine(linha)
        Estado.LogHandle.Read(0)
        return true
    } catch Error as erroLog {
        if IsObject(Estado.Etapa)
            Estado.Etapa.Value := "Falha ao gravar protocolo.txt: " erroLog.Message
        return false
    }
}

FecharLog() {
    if IsObject(Estado.LogHandle) {
        try Estado.LogHandle.Close()
    }
    Estado.LogHandle := 0
    Estado.LogPronto := false
}

; A sessão grava em anexo para preservar o log de uma execução anterior que tenha derrubado o macro.
AbrirLogSessao() {
    FecharLog()
    try {
        Estado.LogHandle := FileOpen(Cfg.Log, "a", "UTF-8")
        Estado.LogPronto := true
        RegistrarOcorrencia("SESSÃO", "Protocolo iniciado")
        return true
    } catch Error as erroLog {
        Estado.LogHandle := 0
        Estado.LogPronto := false
        if IsObject(Estado.Etapa)
            Estado.Etapa.Value := "Falha ao abrir protocolo.txt: " erroLog.Message
        return false
    }
}

PrepararLogExecucao() {
    FecharLog()
    try {
        Estado.LogHandle := FileOpen(Cfg.Log, "w", "UTF-8")
        Estado.LogPronto := true
        return true
    } catch Error as erroLog {
        Estado.LogHandle := 0
        Estado.LogPronto := false
        if IsObject(Estado.Etapa)
            Estado.Etapa.Value := "Falha ao limpar protocolo.txt: " erroLog.Message
        return false
    }
}

RegistrarErroNaoTratado(erro, modo) {
    linha := IsObject(erro) && HasProp(erro, "Line") ? erro.Line : 0
    origem := IsObject(erro) && HasProp(erro, "What") ? erro.What : "valor não-Error"
    RegistrarOcorrencia("ERRO NÃO TRATADO", "Modo=" modo "; linha=" linha "; origem=" origem)
    Etapa("Erro inesperado; consulte Documentos\protocolo.txt")
    return true
}

; OnExit só encerra quando devolve 0; se devolver true o AutoHotkey tenta impedir a saída.
RegistrarSaida(motivo, codigo) {
    RegistrarOcorrencia("SAÍDA", "Motivo=" motivo "; código=" codigo)
    FecharLog()
    return 0
}

; ============================================================================
; Esperas
; ============================================================================

VerificarParada() {
    if Estado.Parar
        throw ParadaSolicitada("Interrompido")
}

Etapa(texto) {
    if Estado.Etapa
        Estado.Etapa.Value := texto "  (F3 interrompe)"
}

; Prazo por decorrido evita overflow do A_TickCount após ~49,7 dias.
Aguardar(condicao, timeoutMs, intervaloMs := 0) {
    if (intervaloMs = 0)
        intervaloMs := Cfg.Poll
    inicio := A_TickCount
    Loop {
        VerificarParada()
        if condicao()
            return true
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= timeoutMs)
            return false
        Sleep(intervaloMs)
    }
}

; O Print to PDF é confirmado quando tamanho do arquivo estabiliza.
AguardarArquivoEstavel(caminho, timeoutMs) {
    inicio := A_TickCount
    tamanho := -1
    desde := A_TickCount
    Loop {
        VerificarParada()
        atual := ArquivoTamanho(caminho)
        if (atual > 0 && atual = tamanho) {
            if (((A_TickCount - desde) & 0xFFFFFFFF) >= Cfg.Estabilidade)
                return true
        } else {
            tamanho := atual
            desde := A_TickCount
        }
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= timeoutMs)
            return false
        Sleep(Cfg.Poll)
    }
}

ArquivoTamanho(caminho) {
    if !FileExist(caminho)
        return -1
    try
        return FileGetSize(caminho)
    catch
        return -1
}

; ============================================================================
; Janelas
; ============================================================================

Id(hwnd) {
    return "ahk_id " hwnd
}

TrazerAFrente(janela, timeoutMs) {
    try {
        if WinActive(janela)
            return true
        if (WinGetMinMax(janela) = -1)
            WinRestore(janela)
        WinActivate(janela)
    } catch {
        return false
    }
    return Aguardar(() => WinActive(janela), timeoutMs)
}

AssinaturaTela(janela, campos := ["hwnd", "classe", "titulo", "controles"]) {
    assinatura := Map()
    for campo in campos {
        switch campo {
            case "hwnd":      assinatura[campo] := WinGetID(janela)
            case "classe":    assinatura[campo] := WinGetClass(janela)
            case "titulo":    assinatura[campo] := WinGetTitle(janela)
            case "controles": assinatura[campo] := WinGetControlsHwnd(janela).Length
            default: throw ValueError("Campo de assinatura desconhecido", "AssinaturaTela", campo)
        }
    }
    return assinatura
}

AssinaturasIguais(a, b) {
    if (a.Count != b.Count)
        return false
    for campo, valor in a {
        if !b.Has(campo) || b[campo] !== valor
            return false
    }
    return true
}

AguardarTelaEstavel(janela, estavelMs, timeoutMs) {
    campos := ["hwnd", "classe", "titulo", "controles"]
    inicio := A_TickCount
    ultima := ""
    estavelDesde := 0
    Loop {
        VerificarParada()
        atual := AssinaturaTela(janela, campos)
        if IsObject(ultima) && AssinaturasIguais(atual, ultima) {
            if (((A_TickCount - estavelDesde) & 0xFFFFFFFF) >= estavelMs)
                return true
        } else {
            estavelDesde := A_TickCount
        }
        ultima := atual
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= timeoutMs)
            return false
        Sleep(Cfg.Poll)
    }
}

AguardarAssinatura(janela, esperada, timeoutMs) {
    campos := []
    for campo in esperada
        campos.Push(campo)
    return Aguardar(() => AssinaturasIguais(AssinaturaTela(janela, campos), esperada), timeoutMs)
}

EsperarTelaPronta(chegou, janela, estavelMs, timeoutMs) {
    if !Aguardar(chegou, timeoutMs) {
        RegistrarOcorrencia("AÇÃO", "Esperar tela '" janela "': NÃO apareceu em " timeoutMs " ms")
        throw ErroFatal("A tela " janela " não apareceu em " timeoutMs " ms.")
    }
    hwnd := WinExist(janela)
    if !hwnd {
        RegistrarOcorrencia("AÇÃO", "Esperar tela '" janela "': apareceu e sumiu")
        throw ErroFatal("A tela " janela " sumiu depois de aparecer.")
    }
    janelaPronta := Id(hwnd)
    if !TrazerAFrente(janelaPronta, timeoutMs) {
        RegistrarOcorrencia("AÇÃO", "Foco em '" janela "' (hwnd " hwnd "): recusado")
        throw ErroFatal("O Windows recusou o foco para a tela " janela " (hwnd " hwnd ").")
    }
    if !AguardarTelaEstavel(janelaPronta, estavelMs, timeoutMs) {
        RegistrarOcorrencia("AÇÃO", "Tela '" janela "' (hwnd " hwnd "): não estabilizou em " estavelMs " ms")
        throw ErroFatal("A tela " janela " apareceu, mas não estabilizou em " estavelMs " ms. Hwnd: " hwnd)
    }
    if !TrazerAFrente(janelaPronta, timeoutMs) {
        RegistrarOcorrencia("AÇÃO", "Foco em '" janela "' (hwnd " hwnd "): recusado após estabilizar")
        throw ErroFatal("O Windows recusou o foco para a tela " janela " (hwnd " hwnd ").")
    }
    RegistrarOcorrencia("AÇÃO", "Tela '" janela "' pronta (hwnd " hwnd ")")
    return hwnd
}

GarantirModulo() {
    if !WinExist(Cfg.Modulo)
        throw ErroFatal("O módulo Faturamento (ifrun60.EXE) não está aberto. Abra e autentique o MV e tente de novo.")
    hwnd := EsperarTelaPronta(() => WinExist(Cfg.Modulo) != 0, Cfg.Modulo, Cfg.Estabilidade, Cfg.TempoTela)
    janela := Id(hwnd)
    return {janela: janela, assinatura: AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])}
}

; ============================================================================
; Controles
; ============================================================================

; Use CampoVazio quando precisar distinguir leitura vazia de falha.
LerTexto(janela, classNN) {
    try return ControlGetText(classNN, janela)
    catch
        return ""
}

CampoVazio(janela, classNN) {
    try return ControlGetText(classNN, janela) = ""
    catch
        return false
}

; O MV pode ignorar ControlSetText; reaplicar o mesmo valor é idempotente.
AplicarEConferir(acionar, conferir, prazoMs) {
    inicio := A_TickCount
    tentativas := 0
    Loop {
        VerificarParada()
        tentativas += 1
        acionar()
        if Aguardar(conferir, Cfg.VerificacaoControle, Cfg.PollControle)
            return Map("ok", true, "tentativas", tentativas)
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= prazoMs)
            return Map("ok", false, "tentativas", tentativas)
    }
}

TentarEscreverTexto(janela, classNN, texto) {
    try ControlSetText(texto, classNN, janela)
    catch
        return false
    return true
}

AguardarTextoControle(janela, classNN, textoEsperado, prazoMs := 500) {
    return Aguardar(
        () => StrCompare(Trim(LerTexto(janela, classNN)), textoEsperado, "On") = 0
        , prazoMs
        , Cfg.PollControle
    )
}

EscreverTexto(janela, classNN, texto) {
    resultado := AplicarEConferir(
        () => TentarEscreverTexto(janela, classNN, texto)
        , () => StrCompare(LerTexto(janela, classNN), texto, "On") = 0
        , Cfg.TempoControle)
    if resultado["ok"]
        RegistrarOcorrencia("AÇÃO", "Escrever em '" classNN "' da janela " janela ": confirmado (tentativas=" resultado["tentativas"] "; caracteres=" StrLen(texto) ")")
    else
        RegistrarOcorrencia("AÇÃO", "Escrever em '" classNN "' da janela " janela ": FALHOU após " resultado["tentativas"] " tentativa(s); caracteres=" StrLen(texto) "; tamanho lido=" StrLen(LerTexto(janela, classNN)))
    return resultado["ok"]
}

; Send exige tela em primeiro plano; o Forms pode ignorar teclas em segundo plano.
EnviarAtalho(janela, atalho) {
    if !TrazerAFrente(janela, Cfg.TempoControle) {
        RegistrarOcorrencia("AÇÃO", "Atalho '" atalho "' na janela " janela ": FALHOU ao focar")
        return false
    }
    try {
        Send(atalho)
        Sleep(Cfg.AssentamentoTecla)
    } catch Error as erro {
        RegistrarOcorrencia("AÇÃO", "Atalho '" atalho "' na janela " janela ": ERRO na linha " erro.Line "; origem=" erro.What)
        throw erro
    }
    RegistrarOcorrencia("AÇÃO", "Atalho '" atalho "' enviado para a janela " janela)
    return true
}

ClicarBotao(janela, classNN) {
    if !TrazerAFrente(janela, Cfg.TempoControle) {
        RegistrarOcorrencia("AÇÃO", "Clique em '" classNN "' da janela " janela ": FALHOU ao focar")
        return false
    }
    VerificarParada()
    atrasoControleAnterior := SetControlDelay(-1)
    try {
        ControlClick(classNN, janela, , , 1, "NA")
        Sleep(Cfg.AssentamentoTecla)
    } catch Error as erro {
        RegistrarOcorrencia("AÇÃO", "Clique em '" classNN "' da janela " janela ": ERRO na linha " erro.Line "; origem=" erro.What)
        throw erro
    } finally {
        SetControlDelay(atrasoControleAnterior)
    }
    RegistrarOcorrencia("AÇÃO", "Clique em '" classNN "' da janela " janela ": enviado")
    return true
}

; Botão Imprimir sem ClassNN; coordenadas do Client medidas na estação.
ClicarPorCoordenada(janela, x, y) {
    if !TrazerAFrente(janela, Cfg.TempoControle) {
        RegistrarOcorrencia("AÇÃO", "Clique em (" x "," y ") da janela " janela ": FALHOU ao focar")
        return false
    }
    VerificarParada()
    try {
        ControlClick("X" x " Y" y, janela, , , 1, "NA")
        Sleep(Cfg.AssentamentoTecla)
    } catch Error as err {
        RegistrarOcorrencia("AÇÃO", "Clique em (" x "," y ") da janela " janela ": ERRO na linha " err.Line "; origem=" err.What)
        throw ErroFatal("Não foi possível clicar no botão Imprimir do preview.")
    }
    RegistrarOcorrencia("AÇÃO", "Clique em (" x "," y ") da janela " janela ": enviado")
    return true
}

LerEscolhaCombo(janela, classNN) {
    try return ControlGetChoice(classNN, janela)
    catch
        return ""
}

EscolherOpcaoCombo(janela, classNN, opcao) {
    resultado := AplicarEConferir(
        () => TentarEscolherOpcaoCombo(janela, classNN, opcao)
        , () => StrCompare(LerEscolhaCombo(janela, classNN), opcao, "On") = 0
        , Cfg.TempoControle)
    if resultado["ok"]
        RegistrarOcorrencia("AÇÃO", "Combo '" classNN "' da janela " janela ": '" opcao "' (tentativas=" resultado["tentativas"] ")")
    else
        RegistrarOcorrencia("AÇÃO", "Combo '" classNN "' da janela " janela ": FALHOU para '" opcao "'; lido='" LerEscolhaCombo(janela, classNN) "'")
    return resultado["ok"]
}

TentarEscolherOpcaoCombo(janela, classNN, opcao) {
    try ControlChooseString(opcao, classNN, janela)
    catch
        return false
    return true
}


; ============================================================================
; Fluxo no MV
; ============================================================================

EsperarRotulo(modal, esperado) {
    atualizado := Aguardar(() => StrCompare(LerTexto(modal, "Edit1"), esperado, "On") = 0
        , Cfg.TempoControle, Cfg.PollControle)
    if !atualizado
        throw ErroFatal("Relatório diferente do esperado. Esperado: '" esperado "'. Lido: '" LerTexto(modal, "Edit1") "'. Os índices variam por estação: ajuste Cfg.IndiceContasParciais e Cfg.IndiceAltas.")
}

; Down é relativo; retry avançaria além do relatório alvo.
AbrirRelatorio(ffcv, indice, rotulo) {
    anterior := WinExist(Cfg.ModalRelatorios)
    Etapa("Abrindo Relatórios Personalizado…")
    RegistrarOcorrencia("AÇÃO", "Abrindo relatório '" rotulo "' (índice " indice ")")
    if !EnviarAtalho(ffcv, Cfg.AtalhoRelatorios)
        throw ErroFatal("Não consegui trazer o FFCV para frente antes de abrir Relatórios Personalizado.")
    hwnd := 0
    hwnd := EsperarTelaPronta(() => (hwnd := WinExist(Cfg.ModalRelatorios)) != 0 && hwnd != anterior
        , Cfg.ModalRelatorios, Cfg.Estabilidade, Cfg.TempoTela)
    modal := Id(hwnd)
    if !EnviarAtalho(modal, "{Down " indice "}")
        throw ErroFatal("Não consegui trazer o modal Relatórios Personalizado para frente antes de escolher o relatório.")
    EsperarRotulo(modal, rotulo)
    RegistrarOcorrencia("AÇÃO", "Relatório '" rotulo "' selecionado (modal " modal ")")
    return modal
}

ApagarPdf(caminho, obrigatorio) {
    if !FileExist(caminho) {
        RegistrarOcorrencia("AÇÃO", "Apagar PDF '" caminho "': não existia")
        return true
    }
    try
        FileDelete(caminho)
    if FileExist(caminho) {
        RegistrarOcorrencia("AÇÃO", "Apagar PDF '" caminho "': FALHOU")
        if obrigatorio
            throw ErroFatal("Não foi possível apagar o PDF anterior: " caminho)
        return false
    }
    RegistrarOcorrencia("AÇÃO", "Apagar PDF '" caminho "': apagado")
    return true
}

FecharPreview(preview, modal) {
    Etapa("Fechando o preview…")
    if !ClicarBotao(preview, "TButton1")
        throw ErroFatal("Não consegui acionar o botão de fechar no preview.")
    if !Aguardar(() => !WinExist(preview), Cfg.TempoTela)
        throw ErroFatal("O preview não fechou em " Cfg.TempoTela " ms.")
    EsperarTelaPronta(() => WinExist(modal) != 0, modal, Cfg.Estabilidade, Cfg.TempoTela)
    RegistrarOcorrencia("AÇÃO", "Preview fechado; modal de relatórios reaberto")
}

; Salva o preview atual como PDF pela impressora "Microsoft Print to PDF".
SalvarPreviewComoPdf(preview, caminho, rotulo) {
    Etapa(rotulo ": preparando o PDF…")
    RegistrarOcorrencia("AÇÃO", "PDF de " rotulo ": destino '" caminho "'")
    if AguardarTextoControle(preview, "TButton1", "Fechar", 500) {
        if !ClicarPorCoordenada(preview, Cfg.CliqueImprimirX, Cfg.CliqueImprimirY)
            throw ErroFatal("Não consegui acionar Imprimir no preview.")
    }
    hwnd := EsperarTelaPronta(() => WinExist(Cfg.DialogoImprimir) != 0, Cfg.DialogoImprimir, Cfg.Estabilidade, Cfg.TempoTela)
    dialogo := Id(hwnd)
    if !EscolherOpcaoCombo(dialogo, "TComboBox2", Cfg.ImpressoraPdf)
        throw ErroFatal("O combo TComboBox2 não ficou em '" Cfg.ImpressoraPdf "'. Lido: '" LerEscolhaCombo(dialogo, "TComboBox2") "'. Confira se a impressora está instalada no Windows.")
    if !ClicarBotao(dialogo, "TButton3")
        throw ErroFatal("Não consegui acionar o botão de salvar no diálogo Imprimir.")
    hwnd := EsperarTelaPronta(() => WinExist(Cfg.DialogoSalvar) != 0, Cfg.DialogoSalvar, Cfg.Estabilidade, Cfg.TempoTela)
    salvar := Id(hwnd)
    Etapa(rotulo ": salvando o PDF…")
    if !EscreverTexto(salvar, "Edit1", caminho)
        throw ErroFatal("O campo Edit1 da janela de salvar não aceitou '" caminho "'. Lido: '" LerTexto(salvar, "Edit1") "'.")
    if !ClicarBotao(salvar, "Button2")
        throw ErroFatal("Não consegui acionar Salvar na janela Salvar Saída de Impressão.")
    if !AguardarArquivoEstavel(caminho, Cfg.TempoTela)
        throw ErroFatal("O PDF não foi gravado ou o tamanho não estabilizou: " caminho)
    if !Aguardar(() => !WinExist(salvar), Cfg.TempoTela)
        throw ErroFatal("A janela Salvar Saída de Impressão não fechou depois de salvar.")
    RegistrarOcorrencia("PDF", rotulo ": gravado '" caminho "' (" ArquivoTamanho(caminho) " bytes)")
}

ContasParciaisNoMv(modal) {
    Etapa("Contas Parciais: gerando o relatório…")
    if !ClicarBotao(modal, "Button2")
        throw ErroFatal("Não consegui acionar Executar no modal Relatórios Personalizado.")
    hwnd := EsperarTelaPronta(() => WinExist(Cfg.Preview) != 0, Cfg.Preview, Cfg.Estabilidade, Cfg.TempoTela)
    preview := Id(hwnd)
    SalvarPreviewComoPdf(preview, Cfg.Pdf, "Contas Parciais")
    FecharPreview(preview, modal)
}

AltasNoMv(modal, op, veioDeContasParciais) {
    if veioDeContasParciais {
        if !EnviarAtalho(modal, "{Down 2}")
            throw ErroFatal("Não consegui trazer o modal Relatórios Personalizado para frente.")
        EsperarRotulo(modal, Cfg.RotuloAltas)
        RegistrarOcorrencia("AÇÃO", "Relatório '" Cfg.RotuloAltas "' selecionado")
    }
    Etapa("Pacientes Altas: preenchendo o filtro…")
    RegistrarOcorrencia("FILTRO", "Altas: data inicial=" op.dataIni "; data final=" op.dataFim "; convênios=" Juntar(op.codigos, ","))
    if !ClicarBotao(modal, "Button2")
        throw ErroFatal("Não consegui acionar Executar no modal Relatórios Personalizado.")
    hwnd := EsperarTelaPronta(() => WinExist(Cfg.DialogoProcurar) != 0, Cfg.DialogoProcurar, Cfg.Estabilidade, Cfg.TempoTela)
    procurar := Id(hwnd)
    if !EscreverTexto(procurar, "TEdit4", op.dataIni)
        throw ErroFatal("A data inicial não foi aceita. Lido: '" LerTexto(procurar, "TEdit4") "'.")
    if !EscreverTexto(procurar, "TEdit3", op.dataFim)
        throw ErroFatal("A data final não foi aceita. Lido: '" LerTexto(procurar, "TEdit3") "'.")
    for _, codigo in op.codigos {
        Etapa("Pacientes Altas: convênio " codigo "…")
        if !EscreverTexto(procurar, "TEdit2", codigo)
            throw ErroFatal("O convênio " codigo " não foi aceito no filtro. Lido: '" LerTexto(procurar, "TEdit2") "'.")
        if !ClicarPorCoordenada(procurar, Cfg.CliqueAdicionarX, Cfg.CliqueAdicionarY)
            throw ErroFatal("Não consegui adicionar o convênio " codigo " à lista.")
        if !Aguardar(() => CampoVazio(procurar, "TEdit2"), Cfg.TempoControle)
            throw ErroFatal("O MV não aceitou o convênio " codigo " (o campo não esvaziou). Nada foi reenviado.")
        RegistrarOcorrencia("AÇÃO", "Convênio " codigo " adicionado ao filtro e campo limpo")
    }
    if !ClicarBotao(procurar, "TButton2")
        throw ErroFatal("Não consegui acionar OK na tela Procurar.")
    hwnd := EsperarTelaPronta(() => WinExist(Cfg.Preview) != 0, Cfg.Preview, Cfg.Estabilidade, Cfg.TempoTela)
    preview := Id(hwnd)
    SalvarPreviewComoPdf(preview, Cfg.PdfAltas, "Pacientes Altas")
    FecharPreview(preview, modal)
}

SairDoRelatorio(modal, ffcv, assinatura) {
    Etapa("Saindo do relatório…")
    if !ClicarBotao(modal, "Button1")
        throw ErroFatal("Não consegui acionar Sair no modal Relatórios Personalizado.")
    if !Aguardar(() => !WinExist(modal), Cfg.TempoTela)
        throw ErroFatal("O modal Relatórios Personalizado não fechou em " Cfg.TempoTela " ms.")
    if !AguardarAssinatura(ffcv, assinatura, Cfg.TempoTela)
        throw ErroFatal("O FFCV não voltou à tela inicial depois de sair do relatório.")
    RegistrarOcorrencia("AÇÃO", "Relatório encerrado; FFCV restaurado")
}

; ============================================================================
; Inflate (RFC 1951)
; ============================================================================

class Inflate {
    static LBase := [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258]
    static LExt := [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0]
    static DBase := [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577]
    static DExt := [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13]
    static OrdemComprimentos := [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]
    static Fixas := 0

    ; Pula o cabeçalho zlib de 2 bytes e ignora o adler32 final.
    static Zlib(origem, inicio, tamanho) {
        return Inflate.Raw(origem, inicio + 2, inicio + tamanho)
    }

    static Raw(origem, posicao, fim) {
        capacidade := 262144
        e := {origem: origem, pos: posicao, fim: fim, bits: 0, nbits: 0, saida: Buffer(capacidade), n: 0, cap: capacidade}
        Loop {
            ultimo := Inflate.Bits(e, 1)
            tipo := Inflate.Bits(e, 2)
            if (tipo = 0) {
                Inflate.Armazenado(e)
            } else if (tipo = 1) {
                fixas := Inflate.TabelasFixas()
                Inflate.Codigos(e, fixas.lt, fixas.dt)
            } else if (tipo = 2) {
                Inflate.Dinamico(e)
            } else {
                throw ErroFatal("Bloco inválido no fluxo comprimido do PDF.")
            }
            if ultimo
                break
        }
        return {buf: e.saida, n: e.n}
    }

    static Bits(e, precisa) {
        valor := e.bits
        while (e.nbits < precisa) {
            if (e.pos >= e.fim)
                throw ErroFatal("O fluxo comprimido do PDF terminou antes do esperado.")
            valor |= NumGet(e.origem, e.pos, "UChar") << e.nbits
            e.pos += 1
            e.nbits += 8
        }
        e.bits := valor >> precisa
        e.nbits -= precisa
        return valor & ((1 << precisa) - 1)
    }

    static Reservar(e, extra) {
        if (e.n + extra <= e.cap)
            return
        novaCapacidade := Max(e.cap * 2, e.n + extra)
        novo := Buffer(novaCapacidade)
        DllCall("kernel32\RtlMoveMemory", "Ptr", novo, "Ptr", e.saida, "UPtr", e.n)
        e.saida := novo
        e.cap := novaCapacidade
    }

    static Armazenado(e) {
        e.bits := 0
        e.nbits := 0
        if (e.pos + 4 > e.fim)
            throw ErroFatal("Bloco armazenado truncado no fluxo do PDF.")
        tamanho := NumGet(e.origem, e.pos, "UShort")
        complemento := NumGet(e.origem, e.pos + 2, "UShort")
        if (tamanho != (~complemento & 0xFFFF))
            throw ErroFatal("Bloco armazenado corrompido no fluxo do PDF.")
        e.pos += 4
        if (e.pos + tamanho > e.fim)
            throw ErroFatal("Bloco armazenado truncado no fluxo do PDF.")
        Inflate.Reservar(e, tamanho)
        DllCall("kernel32\RtlMoveMemory", "Ptr", e.saida.Ptr + e.n, "Ptr", e.origem.Ptr + e.pos, "UPtr", tamanho)
        e.n += tamanho
        e.pos += tamanho
    }

    static Construir(comprimentos, deslocamento, n) {
        cont := []
        Loop 16
            cont.Push(0)
        s := 0
        while (s < n) {
            cont[comprimentos[deslocamento + s + 1] + 1] += 1
            s += 1
        }
        if (cont[1] = n)
            return {cont: cont, simb: []}
        esquerda := 1
        tam := 1
        while (tam <= 15) {
            esquerda <<= 1
            esquerda -= cont[tam + 1]
            if (esquerda < 0)
                throw ErroFatal("Tabela de Huffman inválida no fluxo do PDF.")
            tam += 1
        }
        deslocamentos := []
        Loop 17
            deslocamentos.Push(0)
        tam := 1
        while (tam <= 14) {
            deslocamentos[tam + 2] := deslocamentos[tam + 1] + cont[tam + 1]
            tam += 1
        }
        simb := []
        Loop n
            simb.Push(0)
        s := 0
        while (s < n) {
            c := comprimentos[deslocamento + s + 1]
            if (c != 0) {
                simb[deslocamentos[c + 1] + 1] := s
                deslocamentos[c + 1] += 1
            }
            s += 1
        }
        return {cont: cont, simb: simb}
    }

    static Decodificar(e, tabela) {
        codigo := 0
        primeiro := 0
        indice := 0
        tam := 1
        while (tam <= 15) {
            codigo |= Inflate.Bits(e, 1)
            quantos := tabela.cont[tam + 1]
            if (codigo - quantos < primeiro)
                return tabela.simb[indice + (codigo - primeiro) + 1]
            indice += quantos
            primeiro += quantos
            primeiro <<= 1
            codigo <<= 1
            tam += 1
        }
        throw ErroFatal("Código de Huffman inválido no fluxo do PDF.")
    }

    static TabelasFixas() {
        if IsObject(Inflate.Fixas)
            return Inflate.Fixas
        comprimentos := []
        Loop 144
            comprimentos.Push(8)
        Loop 112
            comprimentos.Push(9)
        Loop 24
            comprimentos.Push(7)
        Loop 8
            comprimentos.Push(8)
        distancias := []
        Loop 30
            distancias.Push(5)
        Inflate.Fixas := {lt: Inflate.Construir(comprimentos, 0, 288), dt: Inflate.Construir(distancias, 0, 30)}
        return Inflate.Fixas
    }

    static Dinamico(e) {
        nlen := Inflate.Bits(e, 5) + 257
        ndist := Inflate.Bits(e, 5) + 1
        ncod := Inflate.Bits(e, 4) + 4
        if (nlen > 286 || ndist > 30)
            throw ErroFatal("Contagem de códigos inválida no fluxo do PDF.")
        comprimentos := []
        Loop 320
            comprimentos.Push(0)
        i := 0
        while (i < ncod) {
            comprimentos[Inflate.OrdemComprimentos[i + 1] + 1] := Inflate.Bits(e, 3)
            i += 1
        }
        tabelaComprimentos := Inflate.Construir(comprimentos, 0, 19)
        comprimentos := []
        Loop 320
            comprimentos.Push(0)
        indice := 0
        while (indice < nlen + ndist) {
            simbolo := Inflate.Decodificar(e, tabelaComprimentos)
            if (simbolo < 16) {
                comprimentos[indice + 1] := simbolo
                indice += 1
                continue
            }
            repete := 0
            tam := 0
            if (simbolo = 16) {
                if (indice = 0)
                    throw ErroFatal("Repetição sem comprimento anterior no fluxo do PDF.")
                tam := comprimentos[indice]
                repete := 3 + Inflate.Bits(e, 2)
            } else if (simbolo = 17) {
                repete := 3 + Inflate.Bits(e, 3)
            } else {
                repete := 11 + Inflate.Bits(e, 7)
            }
            if (indice + repete > nlen + ndist)
                throw ErroFatal("Repetição de comprimentos além do limite no fluxo do PDF.")
            while (repete > 0) {
                comprimentos[indice + 1] := tam
                indice += 1
                repete -= 1
            }
        }
        tabelaLiterais := Inflate.Construir(comprimentos, 0, nlen)
        tabelaDistancias := Inflate.Construir(comprimentos, nlen, ndist)
        Inflate.Codigos(e, tabelaLiterais, tabelaDistancias)
    }

    static Codigos(e, tabelaLiterais, tabelaDistancias) {
        Loop {
            simbolo := Inflate.Decodificar(e, tabelaLiterais)
            if (simbolo < 256) {
                Inflate.Reservar(e, 1)
                NumPut("UChar", simbolo, e.saida, e.n)
                e.n += 1
                continue
            }
            if (simbolo = 256)
                return
            simbolo -= 257
            if (simbolo >= 29)
                throw ErroFatal("Símbolo de comprimento inválido no fluxo do PDF.")
            tamanho := Inflate.LBase[simbolo + 1] + Inflate.Bits(e, Inflate.LExt[simbolo + 1])
            codigoDist := Inflate.Decodificar(e, tabelaDistancias)
            if (codigoDist >= 30)
                throw ErroFatal("Símbolo de distância inválido no fluxo do PDF.")
            distancia := Inflate.DBase[codigoDist + 1] + Inflate.Bits(e, Inflate.DExt[codigoDist + 1])
            if (distancia > e.n)
                throw ErroFatal("Distância além do início da saída no fluxo do PDF.")
            Inflate.Reservar(e, tamanho)
            origem := e.n - distancia
            copiados := 0
            while (copiados < tamanho) {
                NumPut("UChar", NumGet(e.saida, origem, "UChar"), e.saida, e.n)
                origem += 1
                e.n += 1
                copiados += 1
            }
        }
    }
}

; ============================================================================
; Leitura do PDF
; ============================================================================

Ordenar(itens, comparar) {
    total := itens.Length
    if (total < 2)
        return itens.Clone()
    meio := total // 2
    esquerda := []
    direita := []
    for i, item in itens {
        if (i <= meio)
            esquerda.Push(item)
        else
            direita.Push(item)
    }
    esquerda := Ordenar(esquerda, comparar)
    direita := Ordenar(direita, comparar)
    saida := []
    i := 1
    j := 1
    while (i <= esquerda.Length && j <= direita.Length) {
        if (comparar(direita[j], esquerda[i]) < 0) {
            saida.Push(direita[j])
            j += 1
        } else {
            saida.Push(esquerda[i])
            i += 1
        }
    }
    while (i <= esquerda.Length) {
        saida.Push(esquerda[i])
        i += 1
    }
    while (j <= direita.Length) {
        saida.Push(direita[j])
        j += 1
    }
    return saida
}

Juntar(itens, separador) {
    texto := ""
    for i, item in itens
        texto .= (i = 1 ? "" : separador) item
    return texto
}

; Troca NUL por espaço para StrGet preservar offsets; fluxos vêm do Buffer original.
PdfBytesParaTexto(bytes, ini := 0, tam := -1) {
    if (tam < 0)
        tam := bytes.Size - ini
    copia := Buffer(tam, 0)
    if tam
        DllCall("kernel32\RtlMoveMemory", "Ptr", copia, "Ptr", bytes.Ptr + ini, "UPtr", tam)
    Loop tam {
        if (NumGet(copia, A_Index - 1, "UChar") = 0)
            NumPut("UChar", 0x20, copia, A_Index - 1)
    }
    return StrGet(copia, tam, "CP28591")
}

PdfIndexar(texto) {
    objetos := Map()
    posicao := 1
    while (posicao := RegExMatch(texto, "m)^(\d+) 0 obj\s", &m, posicao)) {
        inicio := posicao + m.Len
        fim := InStr(texto, "endobj", true, inicio)
        if !fim
            throw ErroFatal("PDF malformado: o objeto " m[1] " não tem endobj.")
        objetos[Integer(m[1])] := {ini: inicio, fim: fim}
        posicao := fim + 6
    }
    if !objetos.Count
        throw ErroFatal("O arquivo não parece ser um PDF.")
    return objetos
}

PdfCorpo(texto, objetos, numero) {
    if !objetos.Has(numero)
        throw ErroFatal("PDF malformado: o objeto " numero " não existe.")
    objeto := objetos[numero]
    return SubStr(texto, objeto.ini, objeto.fim - objeto.ini)
}

PdfFluxo(texto, objetos, numero) {
    corpo := PdfCorpo(texto, objetos, numero)
    if !RegExMatch(corpo, "s)^(.*?)stream\r?\n", &m)
        throw ErroFatal("PDF: o objeto " numero " não tem fluxo.")
    inicio := objetos[numero].ini + m.Len - 1
    tamanho := 0
    if (RegExMatch(m[1], "/Length\s+(\d+)(?!\s+\d+\s+R)", &l)) {
        tamanho := Integer(l[1])
    } else {
        fimTexto := InStr(texto, "endstream", true, inicio + 1)
        if !fimTexto
            throw ErroFatal("PDF: o fluxo do objeto " numero " não termina.")
        tamanho := fimTexto - 1 - inicio
    }
    return {dic: m[1], ini: inicio, tam: tamanho}
}

PdfDecodificar(bytes, texto, objetos, numero) {
    fluxo := PdfFluxo(texto, objetos, numero)
    if InStr(fluxo.dic, "/FlateDecode") {
        resultado := Inflate.Zlib(bytes, fluxo.ini, fluxo.tam)
        return StrGet(resultado.buf, resultado.n, "CP28591")
    }
    if InStr(fluxo.dic, "/Filter")
        throw ErroFatal("PDF: o objeto " numero " usa um filtro não suportado.")
    return PdfBytesParaTexto(bytes, fluxo.ini, fluxo.tam)
}

PdfPaginas(bytes, texto, objetos) {
    raiz := 0
    for numero, objeto in objetos {
        if RegExMatch(PdfCorpo(texto, objetos, numero), "/Type\s*/Catalog") {
            raiz := numero
            break
        }
    }
    if !raiz
        throw ErroFatal("PDF malformado: sem Catalog.")
    if !RegExMatch(PdfCorpo(texto, objetos, raiz), "/Pages\s+(\d+)\s+0\s+R", &p)
        throw ErroFatal("PDF malformado: o Catalog não aponta para Pages.")
    if !RegExMatch(PdfCorpo(texto, objetos, Integer(p[1])), "s)/Kids\s*\[(.*?)\]", &k)
        throw ErroFatal("PDF malformado: Pages sem Kids.")
    paginas := []
    posicao := 1
    while (posicao := RegExMatch(k[1], "(\d+)\s+0\s+R", &r, posicao)) {
        posicao += r.Len
        corpoPagina := PdfCorpo(texto, objetos, Integer(r[1]))
        if RegExMatch(corpoPagina, "/Type\s*/Pages")
            throw ErroFatal("PDF com árvore de páginas aninhada não é suportado.")
        if !RegExMatch(corpoPagina, "s)/Contents\s*(?:\[(.*?)\]|(\d+)\s+0\s+R)", &c)
            throw ErroFatal("PDF malformado: página sem Contents.")
        referencias := (c[1] != "") ? c[1] : c[2] " 0 R"
        conteudo := ""
        pos2 := 1
        while (pos2 := RegExMatch(referencias, "(\d+)\s+0\s+R", &s, pos2)) {
            pos2 += s.Len
            conteudo .= PdfDecodificar(bytes, texto, objetos, Integer(s[1])) "`n"
        }
        paginas.Push(conteudo)
    }
    if !paginas.Length
        throw ErroFatal("PDF sem páginas.")
    return paginas
}

HexParaTexto(hex) {
    resultado := ""
    posicao := 1
    while (posicao <= StrLen(hex)) {
        resultado .= Chr(Integer("0x" SubStr(hex, posicao, 4)))
        posicao += 4
    }
    return resultado
}

; Várias fontes podem compartilhar o mesmo mapa; fundir só é seguro sem conflito de glifo.
PdfMapaUnicode(bytes, texto, objetos) {
    achados := Map()
    for numero, objeto in objetos {
        if RegExMatch(PdfCorpo(texto, objetos, numero), "/ToUnicode\s+(\d+)\s+0\s+R", &m)
            achados[Integer(m[1])] := true
    }
    if !achados.Count
        throw ErroFatal("O PDF não tem nenhuma fonte com ToUnicode.")
    mapa := Map()
    for numero in achados
        PdfMapaUnicodeLer(PdfDecodificar(bytes, texto, objetos, numero), mapa)
    if !mapa.Count
        throw ErroFatal("ToUnicode vazio no PDF.")
    return mapa
}

PdfMapaUnicodeLer(mapaTexto, mapa) {
    posicao := 1
    while (posicao := RegExMatch(mapaTexto, "s)beginbfchar(.*?)endbfchar", &sec, posicao)) {
        posicao += sec.Len
        p := 1
        while (p := RegExMatch(sec[1], "<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>", &par, p)) {
            p += par.Len
            PdfMapaUnicodeDefinir(mapa, Integer("0x" par[1]), HexParaTexto(par[2]))
        }
    }
    posicao := 1
    while (posicao := RegExMatch(mapaTexto, "s)beginbfrange(.*?)endbfrange", &sec, posicao)) {
        posicao += sec.Len
        if InStr(sec[1], "[")
            throw ErroFatal("ToUnicode com bfrange em lista não é suportado.")
        p := 1
        while (p := RegExMatch(sec[1], "<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>", &faixa, p)) {
            p += faixa.Len
            baixo := Integer("0x" faixa[1])
            alto := Integer("0x" faixa[2])
            destino := Integer("0x" faixa[3])
            glifo := baixo
            while (glifo <= alto) {
                PdfMapaUnicodeDefinir(mapa, glifo, Chr(destino + glifo - baixo))
                glifo += 1
            }
        }
    }
}

PdfMapaUnicodeDefinir(mapa, glifo, valor) {
    if mapa.Has(glifo) {
        if (mapa[glifo] = valor)
            return
        throw ErroFatal("ToUnicode divergente para o glifo " glifo ".")
    }
    mapa[glifo] := valor
}

PdfLogo(bytes, texto, objetos) {
    for numero, objeto in objetos {
        corpo := PdfCorpo(texto, objetos, numero)
        if (RegExMatch(corpo, "/Subtype\s*/Image") && InStr(corpo, "/DCTDecode")) {
            fluxo := PdfFluxo(texto, objetos, numero)
            logo := Buffer(fluxo.tam)
            DllCall("kernel32\RtlMoveMemory", "Ptr", logo, "Ptr", bytes.Ptr + fluxo.ini, "UPtr", fluxo.tam)
            return logo
        }
    }
    throw ErroFatal("O PDF não tem o logotipo (imagem JPEG).")
}

; Cada Tm/TJ vira run; lacunas grandes separam células.
PdfRuns(conteudo, mapa, pagina) {
    runs := []
    posicao := 1
    while (posicao := RegExMatch(conteudo, "1 0 [\d.]+ -1 ([\d.]+) ([\d.]+) Tm\s*\[([^\]]*)\]\s*TJ", &m, posicao)) {
        posicao += m.Len
        celulas := []
        atual := ""
        p := 1
        while (p := RegExMatch(m[3], "<([0-9A-Fa-f]+)>|(-?\d+(?:\.\d+)?)", &t, p)) {
            p += t.Len
            if (t[1] != "") {
                q := 1
                while (q <= StrLen(t[1])) {
                    glifo := Integer("0x" SubStr(t[1], q, 4))
                    if !mapa.Has(glifo)
                        throw ErroFatal("Página " pagina ": glifo " glifo " sem ToUnicode.")
                    atual .= mapa[glifo]
                    q += 4
                }
            } else if (Number(t[2]) <= Cfg.LimiteDeCelula) {
                celulas.Push(atual)
                atual := ""
            }
        }
        celulas.Push(atual)
        runs.Push({x: Number(m[1]), y: Number(m[2]), celulas: celulas})
    }
    return runs
}

PdfCabecalho(runs, dados, pagina, totalPaginas) {
    titulos := []
    for _, run in runs {
        if (run.y >= 100)
            continue
        for _, celula in run.celulas {
            texto := Trim(celula)
            if RegExMatch(texto, "^P\S+gina\s+(\d+)\s+de\s+(\d+)$", &m) {
                if (Integer(m[1]) != pagina || Integer(m[2]) != totalPaginas)
                    throw ErroFatal("Página " pagina ": rótulo de paginação divergente; total real=" totalPaginas ".")
            } else if RegExMatch(texto, "^\d{2}/\d{2}/\d{4} \d{2}:\d{2}:\d{2}$") {
                if (dados.emitido = "")
                    dados.emitido := texto
            } else if (run.x >= 100 && run.x <= 130 && texto != "") {
                titulos.Push({y: run.y, texto: texto})
            }
        }
    }
    if (pagina = 1) {
        titulos := Ordenar(titulos, (a, b) => a.y - b.y)
        if (titulos.Length != 3)
            throw ErroFatal("Página 1: esperadas 3 linhas de título no cabeçalho, achadas " titulos.Length ".")
        for _, titulo in titulos
            dados.titulos.Push(titulo.texto)
    }
}

PdfYDoCabecalhoDeColunas(runs) {
    for _, run in runs {
        for _, celula in run.celulas {
            if (Trim(celula) = "Dias")
                return run.y
        }
    }
    return ""
}

PdfProxima(celulas, &indice, padrao, campo, pagina, linha) {
    if (indice > celulas.Length)
        throw ErroFatal("Página " pagina ", linha " linha ": faltou o campo " campo ".")
    texto := celulas[indice].t
    if !RegExMatch(texto, padrao)
        throw ErroFatal("Página " pagina ", linha " linha ": campo " campo " tem formato inválido.")
    indice += 1
    return texto
}

PdfCampos(runs, pagina, linha) {
    runs := Ordenar(runs, (a, b) => a.x - b.x)
    celulas := []
    for _, run in runs {
        x := run.x
        for _, celula in run.celulas {
            texto := Trim(celula)
            if (texto = "")
                continue
            celulas.Push({x: x, t: texto})
            x := ""
        }
    }
    indice := 1
    dias := ""
    if (celulas.Length && celulas[1].x != "" && celulas[1].x < 30 && RegExMatch(celulas[1].t, "^\d+$")) {
        dias := celulas[1].t
        indice := 2
    }
    if (dias = "")
        throw ErroFatal("Página " pagina ", linha " linha ": faltou o campo Dias.")
    cod := PdfProxima(celulas, &indice, "^\d+$", "Cod.", pagina, linha)
    nome := PdfProxima(celulas, &indice, "^.+$", "Nome_Convênio", pagina, linha)
    atend := ""
    ; O PDF pode colar Nome e Atendimento; separe o bloco final de 7+ dígitos só sem célula seguinte de Atendimento.
    if (RegExMatch(nome, "^(.+\D)(\d{7,})$", &j) && (indice > celulas.Length || !RegExMatch(celulas[indice].t, "^\d{7,}$"))) {
        nome := j[1]
        atend := j[2]
    } else {
        atend := PdfProxima(celulas, &indice, "^\d{7,}$", "Atendimento", pagina, linha)
    }
    conta := PdfProxima(celulas, &indice, "^\d{6}$", "Conta", pagina, linha)
    dataValor := PdfProxima(celulas, &indice, "^\d{2}/\d{2}/\d{4}(?: \d{2}:\d{2}:\d{2})?\s*(?:R\$.*)?$", "Dt_Inicio", pagina, linha)
    RegExMatch(dataValor, "^(\d{2}/\d{2}/\d{4}(?: \d{2}:\d{2}:\d{2})?)\s*(R\$.*)?$", &m)
    dt := m[1]
    valor := Trim(m[2])
    if (valor = "" && indice <= celulas.Length && RegExMatch(celulas[indice].t, "^R\$")) {
        valor := celulas[indice].t
        indice += 1
    }
    restantes := []
    while (indice <= celulas.Length) {
        restantes.Push(celulas[indice].t)
        indice += 1
    }
    unidade := Juntar(restantes, " ")
    if (unidade = "")
        throw ErroFatal("Página " pagina ", linha " linha ": faltou o campo Unidade.")
    return {dias: dias, cod: cod, nome: nome, atend: atend, conta: conta, dt: dt, valor: valor, unidade: unidade}
}

PdfLinhas(runs, dados, pagina) {
    cabecalhoY := PdfYDoCabecalhoDeColunas(runs)
    if (cabecalhoY = "")
        throw ErroFatal("Página " pagina ": não achei a linha de cabeçalho com 'Dias'.")
    dadosRuns := []
    for _, run in runs {
        if (run.y > cabecalhoY + 3)
            dadosRuns.Push(run)
    }
    dadosRuns := Ordenar(dadosRuns, (a, b) => a.y - b.y)
    grupos := []
    for _, run in dadosRuns {
        if (grupos.Length && run.y - grupos[grupos.Length].y0 <= Cfg.ToleranciaLinha)
            grupos[grupos.Length].runs.Push(run)
        else
            grupos.Push({y0: run.y, runs: [run]})
    }
    for numero, grupo in grupos
        dados.linhas.Push(PdfCampos(grupo.runs, pagina, numero))
}

PdfExtrair(caminho) {
    bytes := FileRead(caminho, "RAW")
    texto := PdfBytesParaTexto(bytes)
    objetos := PdfIndexar(texto)
    paginas := PdfPaginas(bytes, texto, objetos)
    mapa := PdfMapaUnicode(bytes, texto, objetos)
    dados := {titulos: [], emitido: "", linhas: [], logo: PdfLogo(bytes, texto, objetos)}
    for numero, conteudo in paginas {
        VerificarParada()
        runs := PdfRuns(conteudo, mapa, numero)
        PdfCabecalho(runs, dados, numero, paginas.Length)
        PdfLinhas(runs, dados, numero)
    }
    if !dados.linhas.Length
        throw ErroFatal("O PDF não tem nenhuma linha de dados.")
    if (dados.emitido = "")
        dados.emitido := FormatTime(A_Now, "dd/MM/yyyy HH:mm:ss")
    return dados
}

; ============================================================================
; Leitura do PDF de Altas (13 colunas)
; ============================================================================

; O rótulo "Página" do relatório de Altas é inconsistente ("1 de 1" em 2 páginas).
PdfAltasCabecalho(runs, dados, pagina, totalPaginas) {
    titulos := []
    for _, item in runs {
        if (item.y >= 100)
            continue
        for _, celula in item.celulas {
            texto := Trim(celula)
            if RegExMatch(texto, "^P\S+gina\s+(\d+)\s+de\s+(\d+)$", &m) {
                if (Integer(m[1]) != pagina || Integer(m[2]) != totalPaginas)
                    RegistrarOcorrencia("AVISO", "PDF Altas página " pagina ": rótulo divergente; total real=" totalPaginas)
            } else if RegExMatch(texto, "^\d{2}/\d{2}/\d{4} \d{2}:\d{2}:\d{2}$") {
                if (dados.emitido = "")
                    dados.emitido := texto
            } else if (item.x >= 100 && item.x <= 130 && texto != "") {
                titulos.Push({y: item.y, texto: texto})
            }
        }
    }
    if (pagina = 1) {
        titulos := Ordenar(titulos, (a, b) => a.y - b.y)
        if (titulos.Length != 3)
            throw ErroFatal("Página 1: esperadas 3 linhas de título no cabeçalho de Altas, achadas " titulos.Length ".")
        for _, titulo in titulos
            dados.titulos.Push(titulo.texto)
    }
}

PdfAltasYDoCabecalho(runs) {
    for _, item in runs {
        for _, celula in item.celulas {
            if (Trim(celula) = "CONVÊNIO")
                return item.y
        }
    }
    return ""
}

PdfAltasColunaDoX(x) {
    melhor := 0
    distancia := 8
    for indice, definicao in Layout.AltasColunas {
        atual := Abs(x - definicao.x)
        if (atual <= distancia) {
            distancia := atual
            melhor := indice
        }
    }
    return melhor
}

; Células coladas no mesmo run pertencem às colunas que o relatório escreve em seguida.
PdfAltasDestinos(base, total) {
    switch base {
        case 1: destinos := [1, 2, 5]
        case 2: destinos := [2, 5]
        case 4: destinos := [4, 12]
        case 6: destinos := [6, 11]
        default: destinos := [base]
    }
    while (destinos.Length < total)
        destinos.Push(destinos[destinos.Length])
    return destinos
}

PdfAltasCampos(runs, pagina, linha) {
    campos := {}
    for _, definicao in Layout.AltasColunas
        campos.%definicao.campo% := ""
    for _, item in runs {
        base := PdfAltasColunaDoX(item.x)
        if !base
            throw ErroFatal("Página " pagina ", linha " linha ": coluna desconhecida em x=" item.x ".")
        destinos := PdfAltasDestinos(base, item.celulas.Length)
        for indice, celula in item.celulas {
            texto := Trim(celula)
            if (texto = "")
                continue
            campo := Layout.AltasColunas[destinos[indice]].campo
            campos.%campo% := (campos.%campo% = "") ? texto : campos.%campo% " " texto
        }
    }
    return campos
}

PdfAltasLinhas(runs, dados, pagina) {
    cabecalhoY := PdfAltasYDoCabecalho(runs)
    if (cabecalhoY = "")
        throw ErroFatal("Página " pagina ": não achei a linha de cabeçalho com 'CONVÊNIO'.")
    dadosRuns := []
    for _, item in runs {
        if (item.y > cabecalhoY + 3)
            dadosRuns.Push(item)
    }
    dadosRuns := Ordenar(dadosRuns, (a, b) => a.y - b.y)
    grupos := []
    for _, item in dadosRuns {
        if (grupos.Length && item.y - grupos[grupos.Length].y0 <= Cfg.ToleranciaLinha)
            grupos[grupos.Length].runs.Push(item)
        else
            grupos.Push({y0: item.y, runs: [item]})
    }
    for numero, grupo in grupos
        dados.linhas.Push(PdfAltasCampos(grupo.runs, pagina, numero))
}

PdfAltasExtrair(caminho) {
    bytes := FileRead(caminho, "RAW")
    texto := PdfBytesParaTexto(bytes)
    objetos := PdfIndexar(texto)
    paginas := PdfPaginas(bytes, texto, objetos)
    mapa := PdfMapaUnicode(bytes, texto, objetos)
    dados := {titulos: [], emitido: "", linhas: [], logo: PdfLogo(bytes, texto, objetos)}
    for numero, conteudo in paginas {
        VerificarParada()
        runs := PdfRuns(conteudo, mapa, numero)
        PdfAltasCabecalho(runs, dados, numero, paginas.Length)
        PdfAltasLinhas(runs, dados, numero)
    }
    if !dados.linhas.Length
        throw ErroFatal("O PDF de Altas não tem nenhuma linha de dados.")
    if (dados.emitido = "")
        dados.emitido := FormatTime(A_Now, "dd/MM/yyyy HH:mm:ss")
    return dados
}

; ============================================================================
; Réplica: filtro, ordenação e medidas
; ============================================================================

NormalizarCodigo(codigo) {
    return LTrim(codigo, "0")
}

CompararTexto(a, b) {
    ; Ignora caixa e acentos na ordenação.
    resultado := DllCall("kernel32\CompareStringW", "UInt", 0x400, "UInt", 3, "Str", a, "Int", -1, "Str", b, "Int", -1, "Int")
    return resultado - 2
}

CompararLinhas(a, b) {
    porNome := CompararTexto(a.nome, b.nome)
    if (porNome != 0)
        return porNome
    if (Integer(a.dias) != Integer(b.dias))
        return Integer(b.dias) - Integer(a.dias)
    return Integer(a.conta) - Integer(b.conta)
}

FiltrarEOrdenar(linhas, codigos) {
    alvos := Map()
    for _, codigo in codigos
        alvos[NormalizarCodigo(codigo)] := true
    filtradas := []
    for _, linha in linhas {
        if alvos.Has(NormalizarCodigo(linha.cod))
            filtradas.Push(linha)
    }
    return Ordenar(filtradas, CompararLinhas)
}

AltasChave(linha) {
    chave := ""
    for _, definicao in Layout.AltasColunas
        chave .= linha.%definicao.campo% "`t"
    return chave
}

; Remove só as linhas em que os 13 campos são idênticos.
AltasUnicas(linhas) {
    vistos := Map()
    unicas := []
    for _, linha in linhas {
        chave := AltasChave(linha)
        if vistos.Has(chave)
            continue
        vistos[chave] := true
        unicas.Push(linha)
    }
    return unicas
}

CompararAltas(a, b) {
    porConvenio := CompararTexto(a.convenio, b.convenio)
    if (porConvenio != 0)
        return porConvenio
    porPaciente := CompararTexto(a.paciente, b.paciente)
    if (porPaciente != 0)
        return porPaciente
    return Integer(a.atend) - Integer(b.atend)
}

; ============================================================================
; GDI: impressão direta na impressora padrão
; ============================================================================

ImpressoraPadrao() {
    tamanho := 0
    DllCall("winspool.drv\GetDefaultPrinterW", "Ptr", 0, "UInt*", &tamanho)
    if !tamanho
        return ""
    destino := Buffer(tamanho * 2, 0)
    if !DllCall("winspool.drv\GetDefaultPrinterW", "Ptr", destino, "UInt*", &tamanho)
        return ""
    return StrGet(destino, "UTF-16")
}

ImpressoraPadraoValida() {
    nome := ImpressoraPadrao()
    if (nome = "")
        throw ErroFatal("Não há impressora padrão no Windows. Defina uma impressora física como padrão e tente de novo.")
    if InStr(nome, "PDF")
        throw ErroFatal("A impressora padrão do Windows é '" nome "'. Defina uma impressora física como padrão: com PDF, o MV abriria um diálogo de salvar.")
    return nome
}

Caps(hdc, indice) {
    return DllCall("gdi32\GetDeviceCaps", "Ptr", hdc, "Int", indice, "Int")
}

GdiX(g, px) {
    return Round(px * g.escX - g.offX)
}

GdiY(g, px) {
    return Round(px * g.escY - g.offY)
}

GdiFonte(g, alturaPx) {
    altura := -Round(alturaPx * g.escY)
    fonte := DllCall("gdi32\CreateFontW", "Int", altura, "Int", 0, "Int", 0, "Int", 0, "Int", 700, "UInt", 0, "UInt", 0, "UInt", 0, "UInt", 1, "UInt", 0, "UInt", 0, "UInt", 0, "UInt", 0, "Str", "Arial", "Ptr")
    if !fonte
        throw ErroFatal("Não foi possível criar a fonte Arial para a impressão.")
    g.fontes.Push(fonte)
    return fonte
}

GdiSelecionar(g, objeto) {
    DllCall("gdi32\SelectObject", "Ptr", g.hdc, "Ptr", objeto, "Ptr")
}

GdiMedir(g, texto) {
    if (texto = "")
        return 0
    medida := Buffer(8, 0)
    DllCall("gdi32\GetTextExtentPoint32W", "Ptr", g.hdc, "Str", texto, "Int", StrLen(texto), "Ptr", medida)
    return NumGet(medida, 0, "Int")
}

GdiTexto(g, fonte, xPx, yPx, texto) {
    if (texto = "")
        return
    GdiSelecionar(g, fonte)
    DllCall("gdi32\ExtTextOutW", "Ptr", g.hdc, "Int", GdiX(g, xPx), "Int", GdiY(g, yPx), "UInt", 0, "Ptr", 0, "Str", texto, "UInt", StrLen(texto), "Ptr", 0)
}

GdiTruncar(g, texto, larguraMax) {
    if (GdiMedir(g, texto) <= larguraMax)
        return texto
    cortado := texto
    while (StrLen(cortado) > 0 && GdiMedir(g, RTrim(cortado) "…") > larguraMax)
        cortado := SubStr(cortado, 1, StrLen(cortado) - 1)
    return RTrim(cortado) "…"
}

GdiCriarCaneta(g) {
    espessura := Max(1, Round(Layout.SeparadorPeso * g.escX))
    traco := Max(1, Round(3.84 * g.escX))
    espaco := Max(1, Round(3.84 * g.escX))
    pincel := Buffer(A_PtrSize = 8 ? 16 : 12, 0)
    NumPut("UInt", 0, pincel, 0)
    NumPut("UInt", Layout.CorSeparador, pincel, 4)
    estilo := Buffer(8, 0)
    NumPut("UInt", traco, estilo, 0)
    NumPut("UInt", espaco, estilo, 4)
    ; PS_GEOMETRIC | PS_ENDCAP_FLAT | PS_USERSTYLE
    caneta := DllCall("gdi32\ExtCreatePen", "UInt", 0x10207, "UInt", espessura, "Ptr", pincel, "UInt", 2, "Ptr", estilo, "Ptr")
    if !caneta
        caneta := DllCall("gdi32\CreatePen", "Int", 0, "Int", 1, "UInt", Layout.CorSeparador, "Ptr")
    if !caneta
        throw ErroFatal("Não foi possível criar a caneta dos separadores.")
    g.caneta := caneta
}

; Só Nome e Unidade podem truncar.
GdiColunas(g, linhas, fontes) {
    GdiSelecionar(g, fontes.linha)
    folga := Layout.Folga * g.escX
    colunas := []
    for _, definicao in Layout.Colunas {
        maior := GdiMedir(g, definicao.titulo)
        for _, linha in linhas
            maior := Max(maior, GdiMedir(g, linha.%definicao.campo%))
        colunas.Push({campo: definicao.campo, titulo: definicao.titulo, numerica: definicao.numerica, natural: maior + folga, largura: 0, x: 0})
    }
    util := (Layout.BordaDireita - Layout.BordaEsquerda) * g.escX
    somaNumericas := 0
    naturalNome := 0
    naturalUnidade := 0
    for _, coluna in colunas {
        if coluna.numerica
            somaNumericas += coluna.natural
        else if (coluna.campo = "nome")
            naturalNome := coluna.natural
        else
            naturalUnidade := coluna.natural
    }
    restante := util - somaNumericas
    minimo := Layout.LarguraMinimaTexto * g.escX
    if (restante < 2 * minimo)
        throw ErroFatal("As colunas numéricas (incluindo Valor) não cabem na página. Nada foi impresso.")
    if (naturalNome + naturalUnidade <= restante) {
        sobra := restante - naturalNome - naturalUnidade
        larguraNome := naturalNome + sobra / 2
    } else {
        larguraNome := restante * naturalNome / (naturalNome + naturalUnidade)
    }
    larguraNome := Min(Max(larguraNome, minimo), restante - minimo)
    x := Layout.BordaEsquerda * g.escX - g.offX
    for _, coluna in colunas {
        if coluna.numerica
            coluna.largura := coluna.natural
        else if (coluna.campo = "nome")
            coluna.largura := larguraNome
        else
            coluna.largura := restante - larguraNome
        coluna.x := x
        x += coluna.largura
    }
    return colunas
}

GdiPreparar(g, linhas, fontes) {
    colunas := GdiColunas(g, linhas, fontes)
    folga := Layout.Folga * g.escX
    for _, coluna in colunas {
        if coluna.numerica
            continue
        for _, linha in linhas
            linha.%coluna.campo% := GdiTruncar(g, linha.%coluna.campo%, coluna.largura - folga)
    }
    return colunas
}

; As 13 colunas de Altas não cabem com a largura natural: colunas fixas mantêm o conteúdo,
; as de texto dividem o espaço restante e são truncadas.
GdiColunasAltas(g, linhas, fontes) {
    folga := Layout.Folga * g.escX
    colunas := []
    somaFixa := 0
    somaFlex := 0
    for _, definicao in Layout.AltasColunas {
        GdiSelecionar(g, fontes.coluna)
        maior := GdiMedir(g, definicao.titulo)
        GdiSelecionar(g, fontes.linha)
        for _, linha in linhas
            maior := Max(maior, GdiMedir(g, linha.%definicao.campo%))
        natural := maior + folga
        coluna := {campo: definicao.campo, titulo: definicao.titulo, fixa: definicao.fixa, natural: natural, largura: 0, x: 0}
        colunas.Push(coluna)
        if definicao.fixa
            somaFixa += natural
        else
            somaFlex += natural
    }
    util := (Layout.BordaDireita - Layout.BordaEsquerda) * g.escX
    restante := util - somaFixa
    qtdFlex := 0
    for _, coluna in colunas
        if !coluna.fixa
            qtdFlex += 1
    minimo := Layout.LarguraMinimaTexto * g.escX
    if (restante < minimo * qtdFlex)
        throw ErroFatal("As 13 colunas de Altas não cabem na largura da página. Nada foi impresso.")
    x := Layout.BordaEsquerda * g.escX - g.offX
    for _, coluna in colunas {
        if coluna.fixa
            coluna.largura := coluna.natural
        else
            coluna.largura := restante * coluna.natural / somaFlex
        coluna.x := x
        x += coluna.largura
    }
    GdiSelecionar(g, fontes.coluna)
    for _, coluna in colunas
        coluna.titulo := GdiTruncar(g, coluna.titulo, coluna.largura - folga)
    return colunas
}

GdiPrepararAltas(g, linhas, fontes) {
    colunas := GdiColunasAltas(g, linhas, fontes)
    folga := Layout.Folga * g.escX
    GdiSelecionar(g, fontes.linha)
    for _, coluna in colunas {
        if coluna.fixa
            continue
        for _, linha in linhas
            linha.%coluna.campo% := GdiTruncar(g, linha.%coluna.campo%, coluna.largura - folga)
    }
    return colunas
}

GdiDesenharLogo(g, dados) {
    grafico := 0
    DllCall("gdiplus\GdipCreateFromHDC", "Ptr", g.hdc, "Ptr*", &grafico)
    if !grafico
        throw ErroFatal("Não foi possível desenhar o logotipo (GDI+).")
    ; Em DC de impressora o GDI+ assume 1/100 de polegada por padrão; as medidas daqui são em pixels do dispositivo.
    DllCall("gdiplus\GdipSetPageUnit", "Ptr", grafico, "Int", 2)
    DllCall("gdiplus\GdipDrawImageRectI", "Ptr", grafico, "Ptr", g.bmp, "Int", GdiX(g, Layout.LogoX), "Int", GdiY(g, Layout.LogoY), "Int", Round(Layout.LogoLargura * g.escX), "Int", Round(Layout.LogoAltura * g.escY))
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", grafico)
}

; StartPage/EndPage ficam no chamador para permitir renderização em DC de memória.
GdiPagina(g, dados, linhas, colunas, fontes, pagina, totalPaginas) {
    DllCall("gdi32\SetBkMode", "Ptr", g.hdc, "Int", 1)
    DllCall("gdi32\SetTextColor", "Ptr", g.hdc, "UInt", 0)
    DllCall("gdi32\SetTextAlign", "Ptr", g.hdc, "UInt", 24)
    GdiDesenharLogo(g, dados)
    for i, titulo in dados.titulos
        GdiTexto(g, fontes.titulo, Layout.TituloX, Layout.TituloY[i], titulo)
    GdiTexto(g, fontes.cabecalho, Layout.PaginaX, Layout.PaginaY, "Página " pagina " de " totalPaginas)
    GdiTexto(g, fontes.cabecalho, Layout.EmitidoRotuloX, Layout.EmitidoY, "Emitido em:")
    GdiTexto(g, fontes.cabecalho, Layout.EmitidoValorX, Layout.EmitidoY, dados.emitido)
    fonteColuna := fontes.HasProp("coluna") ? fontes.coluna : fontes.linha
    for _, coluna in colunas
        GdiTextoDev(g, fonteColuna, coluna.x, GdiY(g, Layout.ColunasY), coluna.titulo)
    inicio := (pagina - 1) * Layout.LinhasPorPagina + 1
    fim := Min(pagina * Layout.LinhasPorPagina, linhas.Length)
    GdiSelecionar(g, g.caneta)
    posicao := 0
    while (inicio + posicao <= fim) {
        linha := linhas[inicio + posicao]
        base := Layout.PrimeiraLinhaY + Layout.PassoLinha * posicao
        for _, coluna in colunas
            GdiTextoDev(g, fontes.linha, coluna.x, GdiY(g, base), linha.%coluna.campo%)
        separador := GdiY(g, base + Layout.SeparadorDeslocamento)
        DllCall("gdi32\MoveToEx", "Ptr", g.hdc, "Int", GdiX(g, Layout.BordaEsquerda), "Int", separador, "Ptr", 0)
        DllCall("gdi32\LineTo", "Ptr", g.hdc, "Int", GdiX(g, Layout.BordaDireita), "Int", separador)
        posicao += 1
    }
}

GdiTextoDev(g, fonte, xDev, yDev, texto) {
    if (texto = "")
        return
    GdiSelecionar(g, fonte)
    DllCall("gdi32\ExtTextOutW", "Ptr", g.hdc, "Int", Round(xDev), "Int", yDev, "UInt", 0, "Ptr", 0, "Str", texto, "UInt", StrLen(texto), "Ptr", 0)
}

; GdiplusShutdown derruba o processo nesta estação (0xC0000005), então o GDI+ é iniciado
; uma única vez e permanece ativo até o fim da sessão. As imagens são liberadas por impressão.
GdiIniciarGdiPlus(g, dados) {
    if !Estado.GdiplusToken {
        RegistrarOcorrencia("GDI+", "Iniciando GDI+ para a sessão")
        entrada := Buffer(A_PtrSize = 8 ? 24 : 16, 0)
        NumPut("UInt", 1, entrada, 0)
        token := 0
        resultado := DllCall("gdiplus\GdiplusStartup", "UPtr*", &token, "Ptr", entrada, "Ptr", 0, "Int")
        if (resultado != 0) {
            RegistrarOcorrencia("GDI+", "GdiplusStartup falhou; código=" resultado)
            throw ErroFatal("Não foi possível iniciar o GDI+.")
        }
        Estado.GdiplusToken := token
        RegistrarOcorrencia("GDI+", "GDI+ iniciado; token mantido até o fim da sessão")
    } else {
        RegistrarOcorrencia("GDI+", "Reutilizando GDI+ ativo")
    }
    g.fluxo := DllCall("shlwapi\SHCreateMemStream", "Ptr", dados.logo, "UInt", dados.logo.Size, "Ptr")
    if !g.fluxo {
        RegistrarOcorrencia("GDI+", "Falha ao criar stream de memória para o logotipo")
        throw ErroFatal("Não foi possível carregar o logotipo na memória.")
    }
    imagem := 0
    resultado := DllCall("gdiplus\GdipCreateBitmapFromStream", "Ptr", g.fluxo, "Ptr*", &imagem)
    if (resultado != 0 || !imagem) {
        RegistrarOcorrencia("GDI+", "Falha ao decodificar logotipo; código=" resultado)
        throw ErroFatal("O logotipo do PDF não pôde ser decodificado.")
    }
    g.bmp := imagem
    RegistrarOcorrencia("GDI+", "Logotipo carregado em memória")
}

GdiLiberar(g) {
    if g.hdc {
        DllCall("gdi32\SelectObject", "Ptr", g.hdc, "Ptr", DllCall("gdi32\GetStockObject", "Int", 13, "Ptr"), "Ptr")
        DllCall("gdi32\SelectObject", "Ptr", g.hdc, "Ptr", DllCall("gdi32\GetStockObject", "Int", 7, "Ptr"), "Ptr")
    }
    for _, fonte in g.fontes
        DllCall("gdi32\DeleteObject", "Ptr", fonte)
    if g.caneta
        DllCall("gdi32\DeleteObject", "Ptr", g.caneta)
    if g.bmp
        DllCall("gdiplus\GdipDisposeImage", "Ptr", g.bmp)
    if g.fluxo
        ObjRelease(g.fluxo)
    if g.hdc
        DllCall("gdi32\DeleteDC", "Ptr", g.hdc)
}

ImprimirReplica(impressora, dados, linhas, altas := false) {
    RegistrarOcorrencia("IMPRESSÃO", "Criando contexto de dispositivo para '" impressora "'")
    hdc := DllCall("gdi32\CreateDCW", "Str", "WINSPOOL", "Str", impressora, "Ptr", 0, "Ptr", 0, "Ptr")
    if !hdc {
        RegistrarOcorrencia("IMPRESSÃO", "CreateDC falhou para '" impressora "'")
        throw ErroFatal("Não foi possível abrir a impressora padrão: " impressora)
    }
    RegistrarOcorrencia("IMPRESSÃO", "Contexto de dispositivo criado")
    g := {hdc: hdc, escX: 0, escY: 0, offX: 0, offY: 0, fontes: [], caneta: 0, bmp: 0, fluxo: 0, docIniciado: false}
    try {
        g.escX := Caps(hdc, 88) / 96
        g.escY := Caps(hdc, 90) / 96
        g.offX := Caps(hdc, 112)
        g.offY := Caps(hdc, 113)
        if altas {
            fontes := {titulo: GdiFonte(g, Layout.PxTitulo), cabecalho: GdiFonte(g, Layout.PxCabecalho), coluna: GdiFonte(g, Layout.AltasPxColuna), linha: GdiFonte(g, Layout.AltasPxLinha)}
            colunas := GdiPrepararAltas(g, linhas, fontes)
            nomeDocumento := Cfg.NomeDocumentoAltas
        } else {
            fontes := {titulo: GdiFonte(g, Layout.PxTitulo), cabecalho: GdiFonte(g, Layout.PxCabecalho), linha: GdiFonte(g, Layout.PxLinha)}
            colunas := GdiPreparar(g, linhas, fontes)
            nomeDocumento := Cfg.NomeDocumento
        }
        GdiCriarCaneta(g)
        GdiIniciarGdiPlus(g, dados)
        totalPaginas := Ceil(linhas.Length / Layout.LinhasPorPagina)
        RegistrarOcorrencia("IMPRESSÃO", (altas ? "Altas" : "Contas Parciais") ": " linhas.Length " linha(s), " totalPaginas " página(s) para '" impressora "'")
        tamanhoInfo := (A_PtrSize = 8) ? 40 : 20
        info := Buffer(tamanhoInfo, 0)
        NumPut("Int", tamanhoInfo, info, 0)
        NumPut("Ptr", StrPtr(nomeDocumento), info, A_PtrSize)
        RegistrarOcorrencia("IMPRESSÃO", "StartDoc solicitado para '" nomeDocumento "'")
        resultado := DllCall("gdi32\StartDocW", "Ptr", hdc, "Ptr", info, "Int")
        if (resultado <= 0) {
            RegistrarOcorrencia("IMPRESSÃO", "StartDoc falhou; código=" resultado)
            throw ErroFatal("A impressora recusou iniciar o documento.")
        }
        g.docIniciado := true
        RegistrarOcorrencia("IMPRESSÃO", "Documento iniciado; identificador=" resultado)
        pagina := 1
        while (pagina <= totalPaginas) {
            VerificarParada()
            Etapa("Imprimindo a página " pagina " de " totalPaginas "…")
            RegistrarOcorrencia("IMPRESSÃO", "Iniciando página " pagina " de " totalPaginas)
            resultado := DllCall("gdi32\StartPage", "Ptr", hdc, "Int")
            if (resultado <= 0) {
                RegistrarOcorrencia("IMPRESSÃO", "StartPage falhou na página " pagina "; código=" resultado)
                throw ErroFatal("A impressora recusou iniciar a página " pagina ".")
            }
            GdiPagina(g, dados, linhas, colunas, fontes, pagina, totalPaginas)
            RegistrarOcorrencia("IMPRESSÃO", "Conteúdo da página " pagina " renderizado")
            resultado := DllCall("gdi32\EndPage", "Ptr", hdc, "Int")
            if (resultado <= 0) {
                RegistrarOcorrencia("IMPRESSÃO", "EndPage falhou na página " pagina "; código=" resultado)
                throw ErroFatal("A impressora recusou finalizar a página " pagina ".")
            }
            RegistrarOcorrencia("IMPRESSÃO", "Página " pagina " finalizada")
            pagina += 1
        }
        RegistrarOcorrencia("IMPRESSÃO", "EndDoc solicitado")
        resultado := DllCall("gdi32\EndDoc", "Ptr", hdc, "Int")
        if (resultado <= 0) {
            RegistrarOcorrencia("IMPRESSÃO", "EndDoc falhou; código=" resultado)
            throw ErroFatal("Falha ao finalizar o documento de impressão.")
        }
        g.docIniciado := false
        RegistrarOcorrencia("IMPRESSÃO", "Documento finalizado")
        return totalPaginas
    } catch Error as e {
        RegistrarOcorrencia("IMPRESSÃO", "Erro na linha " e.Line "; origem=" e.What)
        if g.docIniciado {
            RegistrarOcorrencia("IMPRESSÃO", "AbortDoc solicitado após falha")
            resultado := DllCall("gdi32\AbortDoc", "Ptr", hdc, "Int")
            RegistrarOcorrencia("IMPRESSÃO", "AbortDoc concluído; código=" resultado)
        }
        throw e
    } finally {
        RegistrarOcorrencia("GDI+", "Liberando imagem, stream e recursos GDI da impressão")
        GdiLiberar(g)
        RegistrarOcorrencia("GDI+", "Recursos da impressão liberados; GDI+ continua ativo")
    }
}

; ============================================================================
; Rodada completa
; ============================================================================

ReplicaDoPdf(caminho, op, impressora) {
    Etapa("Lendo o PDF de Contas Parciais…")
    dados := PdfExtrair(caminho)
    RegistrarOcorrencia("PDF", "Contas Parciais: " dados.linhas.Length " linha(s), " dados.titulos.Length " título(s)")
    apagou := ApagarPdf(caminho, false)
    aviso := apagou ? "" : "`nAviso: não foi possível apagar " caminho " (contém dados de pacientes). Apague manualmente."
    linhas := FiltrarEOrdenar(dados.linhas, op.codigos)
    if !linhas.Length
        return "Contas Parciais: nenhuma conta para os códigos " Juntar(op.codigos, ", ") ". Nada foi impresso." aviso
    paginas := ImprimirReplica(impressora, dados, linhas)
    return "Contas Parciais: " linhas.Length " linha(s) em " paginas " página(s) impressa(s)." aviso
}

ReplicaAltasDoPdf(caminho, impressora) {
    Etapa("Lendo o PDF de Altas…")
    dados := PdfAltasExtrair(caminho)
    RegistrarOcorrencia("PDF", "Altas: " dados.linhas.Length " linha(s) extraída(s)")
    linhas := AltasUnicas(dados.linhas)
    RegistrarOcorrencia("ALTAS", "Linhas únicas após remover duplicadas: " linhas.Length)
    if !linhas.Length {
        apagou := ApagarPdf(caminho, false)
        aviso := apagou ? "" : "`nAviso: não foi possível apagar " caminho " (contém dados de pacientes). Apague manualmente."
        return "Pacientes Altas: nenhuma linha no PDF. Nada foi impresso." aviso
    }
    linhas := Ordenar(linhas, CompararAltas)
    paginas := ImprimirReplica(impressora, dados, linhas, true)
    apagou := ApagarPdf(caminho, false)
    aviso := apagou ? "" : "`nAviso: não foi possível apagar " caminho " (contém dados de pacientes). Apague manualmente."
    return "Pacientes Altas: " linhas.Length " linha(s) em " paginas " página(s) impressa(s)." aviso
}

Rodada(op) {
    impressora := ImpressoraPadraoValida()
    Estado.Parar := false
    altasPdfProcessado := false
    if op.cp
        ApagarPdf(Cfg.Pdf, true)
    if op.altas
        ApagarPdf(Cfg.PdfAltas, true)
    Hotkey("$F3", "On")
    try {
        RegistrarOcorrencia("RODADA", "Iniciada: Contas Parciais=" op.cp "; Altas=" op.altas)
        Etapa("Verificando o módulo Faturamento…")
        ffcv := GarantirModulo()
        modal := AbrirRelatorio(ffcv.janela, op.cp ? Cfg.IndiceContasParciais : Cfg.IndiceAltas, op.cp ? Cfg.RotuloContasParciais : Cfg.RotuloAltas)
        if op.cp {
            ContasParciaisNoMv(modal)
            if !op.altas
                SairDoRelatorio(modal, ffcv.janela, ffcv.assinatura)
        }
        if op.altas {
            AltasNoMv(modal, op, op.cp)
            SairDoRelatorio(modal, ffcv.janela, ffcv.assinatura)
        }
        resumo := []
        if op.cp
            resumo.Push(ReplicaDoPdf(Cfg.Pdf, op, impressora))
        if op.altas {
            resumo.Push(ReplicaAltasDoPdf(Cfg.PdfAltas, impressora))
            altasPdfProcessado := true
        }
        return Juntar(resumo, "`n")
    } finally {
        Hotkey("$F3", "Off")
        ApagarPdf(Cfg.Pdf, false)
        if (!altasPdfProcessado && FileExist(Cfg.PdfAltas))
            ApagarPdf(Cfg.PdfAltas, false)
    }
}

; ============================================================================
; Gui e validação
; ============================================================================

ValidarCodigos(texto) {
    codigos := []
    vistos := Map()
    for _, bruto in StrSplit(texto, ",") {
        item := Trim(bruto)
        if (item = "")
            continue
        if !RegExMatch(item, "^\d{" Cfg.MinimoDigitosCodigo ",}$")
            throw ErroFatal("Código inválido. Use só dígitos, com no mínimo " Cfg.MinimoDigitosCodigo ".")
        chave := NormalizarCodigo(item)
        if vistos.Has(chave)
            continue
        vistos[chave] := true
        codigos.Push(item)
    }
    if !codigos.Length
        throw ErroFatal("Informe ao menos um código de convênio.")
    return codigos
}

ValidarEntradas(ui) {
    op := {cp: ui.cbCp.Value = 1, altas: ui.cbAltas.Value = 1, codigos: ValidarCodigos(ui.codigos.Value), dataIni: "", dataFim: ""}
    if op.altas {
        if (ui.dataIni.Value > ui.dataFim.Value)
            throw ErroFatal("A data inicial não pode ser maior que a data final.")
        op.dataIni := FormatTime(ui.dataIni.Value "000000", "dd/MM/yyyy")
        op.dataFim := FormatTime(ui.dataFim.Value "000000", "dd/MM/yyyy")
    }
    return op
}

HabilitarControles(ui, habilitar) {
    ui.codigos.Enabled := habilitar
    ui.cbCp.Enabled := habilitar
    ui.cbAltas.Enabled := habilitar
    HabilitarData(ui.dataIni, habilitar && ui.cbAltas.Value = 1)
    HabilitarData(ui.dataFim, habilitar && ui.cbAltas.Value = 1)
    ui.iniciar.Enabled := habilitar
}

AoMarcar(ui, este, *) {
    if (!ui.cbCp.Value && !ui.cbAltas.Value)
        este.Value := 1
    HabilitarData(ui.dataIni, ui.cbAltas.Value = 1)
    HabilitarData(ui.dataFim, ui.cbAltas.Value = 1)
}

HabilitarData(data, habilitar) {
    data.Enabled := habilitar
    data.Controle.Enabled := habilitar
}

AbrirCalendarioNoClique(wParam, lParam, msg, hwnd) {
    ; Ignora cliques dentro do próprio popup do calendário
    if (IsObject(Estado.CalendarioPopup) && (hwnd = Estado.CalendarioPopup.Hwnd || hwnd = Estado.Calendario.Hwnd))
        return

    if !Estado.CamposData.Has(hwnd) {
        FecharCalendario()
        return
    }

    data := Estado.CamposData[hwnd]
    if !data.Enabled
        return 0

    MostrarCalendario(data)
    return 0
}

MostrarCalendario(data) {
    FecharCalendario()
    Estado.DataAtiva := data

    ; +Owner vincula o popup à janela principal sem roubar a ativação dela
    popup := Gui("+ToolWindow -Caption +Border +Owner" Estado.JanelaPrincipal)
    popup.SetFont("s10", "Segoe UI")

    calendario := popup.AddMonthCal(, data.Value)
    calendario.OnEvent("Change", SelecionarDataCalendario)
    popup.OnEvent("Escape", FecharCalendario)

    Estado.CalendarioPopup := popup
    Estado.Calendario := calendario

    retangulo := Buffer(16, 0)
    if !DllCall("user32\GetWindowRect", "Ptr", data.Controle.Hwnd, "Ptr", retangulo)
        throw ErroFatal("Não foi possível posicionar o calendário.")

    x := NumGet(retangulo, 0, "Int")
    y := NumGet(retangulo, 12, "Int") + 2
    popup.Show("x" x " y" y " AutoSize NA")
}

SelecionarDataCalendario(calendario, *) {
    data := Estado.DataAtiva
    if !IsObject(data)
        return

    ; Captura o valor antes de destruir o popup
    novaData := calendario.Value
    data.Value := novaData
    data.Controle.Value := FormatTime(novaData "000000", "dd/MM/yyyy")

    ; Agenda o fechamento para o próximo ciclo para não quebrar o evento do MonthCal
    SetTimer(FecharCalendario, -10)
}

AoIniciar(ui, *) {
    if !PrepararLogExecucao() {
        Etapa("Execução cancelada; não foi possível limpar protocolo.txt")
        return
    }
    RegistrarOcorrencia("INÍCIO", "Execução iniciada")
    try {
        op := ValidarEntradas(ui)
    } catch ErroFatal as e {
        gravado := RegistrarOcorrencia("ENTRADA INVÁLIDA", e.Message)
        Etapa(gravado ? "Erro de entrada; consulte Documentos\protocolo.txt" : "Erro de entrada; não foi possível gravar o log")
        return
    }
    HabilitarControles(ui, false)
    try {
        resumo := Rodada(op)
        RegistrarOcorrencia("CONCLUÍDO", resumo)
        Etapa("Concluído.")
        MsgBox(resumo, "Concluído", 0x40)
    } catch ParadaSolicitada {
        gravado := RegistrarOcorrencia("INTERROMPIDO", "Interrompido com F3. O MV foi deixado como está.")
        Etapa(gravado ? "Interrompido; consulte Documentos\protocolo.txt" : "Interrompido; não foi possível gravar o log")
    } catch ErroFatal as e {
        gravado := RegistrarOcorrencia("ERRO", e.Message)
        Etapa(gravado ? "Erro; consulte Documentos\protocolo.txt" : "Erro; não foi possível gravar o log")
    } catch Error as e {
        gravado := RegistrarOcorrencia("ERRO INESPERADO", "Linha=" e.Line "; origem=" e.What)
        Etapa(gravado ? "Erro inesperado; consulte Documentos\protocolo.txt" : "Erro inesperado; não foi possível gravar o log")
    } finally {
        HabilitarControles(ui, true)
        RegistrarOcorrencia("FIM", "Execução encerrada; controles reabilitados")
    }
}

FecharCalendario(*) {
    popup := Estado.CalendarioPopup
    Estado.CalendarioPopup := 0
    Estado.Calendario := 0
    Estado.DataAtiva := 0
    if IsObject(popup)
        try popup.Destroy()
}

FecharCalendarioAoDesativar(wParam, lParam, msg, hwnd) {
    if (hwnd != Estado.JanelaPrincipal)
        return

    ativado := (wParam & 0xFFFF)
    ; Só fecha se a janela principal perdeu o foco para OUTRO programa (não para o calendário)
    if (!ativado) {
        if (!IsObject(Estado.CalendarioPopup) || lParam != Estado.CalendarioPopup.Hwnd)
            FecharCalendario()
    }
}

; Só recalcula o par (ontem/ontem) se o dia realmente virou desde a última vez.
Estado.UltimoDia := FormatTime(A_Now, "yyyyMMdd")

DefinirDatasPadrao() {
    hoje := FormatTime(A_Now, "yyyyMMdd")
    if (Estado.UltimoDia = hoje)
        return

    Estado.UltimoDia := hoje
    ontem := FormatTime(DateAdd(A_Now, -1, "Days"), "yyyyMMdd")
    for _, data in Estado.CamposData {
        data.Value := ontem
        data.Controle.Value := FormatTime(ontem "000000", "dd/MM/yyyy")
    }
}

AtualizarDatasAoAtivar(wParam, lParam, msg, hwnd) {
    if (hwnd = Estado.JanelaPrincipal && (wParam & 0xFFFF))
        DefinirDatasPadrao()
}

AoRestaurarJanela(janela, minMax, *) {
    if (minMax != -1)
        DefinirDatasPadrao()
}

AoPararF3(*) {
    Estado.Parar := true
}

Principal() {
    ui := {}
    janela := Gui("-MaximizeBox", "Protocolo")
    janela.SetFont("s10", "Segoe UI")
    ontem := FormatTime(DateAdd(A_Now, -1, "Days"), "yyyyMMdd")
    janela.AddText("w320", "Códigos de convênio (ex.: 930, 450)")
    ui.codigos := janela.AddEdit("w320")
    janela.AddText("w150", "Data inicial")
    janela.AddText("x+20 yp w150", "Data final")
    ui.dataIni := {Value: ontem, Enabled: true, Controle: janela.AddEdit("xm w150 ReadOnly", FormatTime(ontem "000000", "dd/MM/yyyy"))}
    ui.dataFim := {Value: ontem, Enabled: true, Controle: janela.AddEdit("x+20 yp w150 ReadOnly", FormatTime(ontem "000000", "dd/MM/yyyy"))}
    Estado.CamposData := Map(ui.dataIni.Controle.Hwnd, ui.dataIni, ui.dataFim.Controle.Hwnd, ui.dataFim)
    ui.cbCp := janela.AddCheckbox("xm Checked", "Contas Parciais")
    ui.cbAltas := janela.AddCheckbox("x+20 yp Checked", "Pacientes Altas")
    ui.cbCp.GetPos(&cpX, &cpY, &cpW, &cpH)
    ui.cbAltas.GetPos(&altasX, &altasY, &altasW, &altasH)
    ui.codigos.GetPos(&codigosX, , &codigosW)
    limiteDireito := codigosX + codigosW
    ui.cbAltas.Move(limiteDireito - altasW, altasY)
    ui.cbCp.Move(codigosX, cpY)
    ui.iniciar := janela.AddButton("xm w320 Default", "Iniciar")
    ui.status := janela.AddText("xm w320 h20", "Pronto.  (F3 interrompe)")
    Estado.Etapa := ui.status
    Estado.JanelaPrincipal := janela.Hwnd
    ui.cbCp.OnEvent("Click", AoMarcar.Bind(ui, ui.cbCp))
    ui.cbAltas.OnEvent("Click", AoMarcar.Bind(ui, ui.cbAltas))
    ui.iniciar.OnEvent("Click", AoIniciar.Bind(ui))
    janela.OnEvent("Close", (*) => (FecharCalendario(), ExitApp()))
    OnError(RegistrarErroNaoTratado)
    OnMessage(0x0201, AbrirCalendarioNoClique)
    OnMessage(0x0006, FecharCalendarioAoDesativar)
    OnMessage(0x0006, AtualizarDatasAoAtivar)
    janela.OnEvent("Size", AoRestaurarJanela)
    OnExit(RegistrarSaida)
    Hotkey("$F3", AoPararF3, "Off")
    AbrirLogSessao()
    janela.Show()
    Persistent()
}

Principal()
