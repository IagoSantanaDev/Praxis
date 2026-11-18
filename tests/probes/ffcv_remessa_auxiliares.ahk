#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova os auxiliares da tela de manutencao de remessa: resolucao das dezenove
; imagens, recusa de entrada antes do MV, os quatro ClassNN do campo de conta,
; o nome do mes por extenso e o significado dos sete popups de erro.
;
; O caminho de runtime das imagens e resolvido sob A_ScriptDir, e aqui isso e
; tests\probes, entao o probe copia os assets reais para o lado dele pelo nome de
; distribuicao e apaga tudo no fim.

#Include ajudantes.ahk
#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\captura.ahk
#Include ..\..\lib\telas\ffcv_remessa\constantes.ahk
#Include ..\..\lib\telas\ffcv_remessa\auxiliares.ahk

probe_marcador := A_Temp "\Praxis\ffcv_remessa_auxiliares-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

pastaImagemProbe := A_ScriptDir "\ImageSearch"
DirCreate(pastaImagemProbe)

; Chave -> origem relativa a `assets\`. A chave é o nome no json e a origem é o
; arquivo de onde ela sai, porque não são mais o mesmo nome: `ffcv_lista_valores`
; e `ffcv_remessa_criada` saem do bucket do MV, e `ffcv_dados_controles` e
; `ffcv_conta_inserida` mudaram de arquivo ao serem renomeadas. Uma lista só de
; nomes quebrava em silêncio quando qualquer uma delas saía da pasta do fluxo.
; `SplitPath` no v2 exige referência de variável no segundo parâmetro: passar a
; literal "v" estoura em runtime, e o erro aparece longe da linha que copiou.
NomeDoAsset(origem) {
    SplitPath(origem, &arquivo)
    return arquivo
}

imagensFfcv := Map(
    "ffcv_lista_valores", "mv\mv_consulta.png",
    "ffcv_dados_controles", "ffcv_remessa\ffcv_foco_grid.png",
    "ffcv_campo_tipo", "ffcv_remessa\ffcv_campo_tipo.png",
    "ffcv_remessa_criada", "mv\mv_salvo.png",
    "ffcv_conta_inserida", "ffcv_remessa\ffcv_f10_sem_alteracao.png",
    "erro_conta_aberta", "ffcv_remessa\erro_conta_aberta.png",
    "erro_campo_obrigatorio", "ffcv_remessa\erro_campo_obrigatorio.png",
    "erro_conta_ja_inclusa", "ffcv_remessa\erro_conta_ja_inclusa.png",
    "erro_fora_do_filtro", "ffcv_remessa\erro_fora_do_filtro.png",
    "erro_conta_outra_remessa", "ffcv_remessa\erro_conta_outra_remessa.png",
    "erro_conta_remessa_conflitante", "ffcv_remessa\erro_conta_remessa_conflitante.png",
    "erro_tipo_diferente_remessa", "ffcv_remessa\erro_tipo_diferente_remessa.png",
    "ffcv_competencia_formulario", "ffcv_remessa\ffcv_competencia_formulario.png",
    "ffcv_competencia_descricao", "ffcv_remessa\ffcv_competencia_descricao.png",
    "ffcv_competencia_campo", "ffcv_remessa\ffcv_competencia_campo.png",
    "ffcv_remessa_sinal", "ffcv_remessa\ffcv_remessa_sinal.png",
    "ffcv_campo_conta", "ffcv_remessa\ffcv_campo_conta.png",
    "ffcv_popup_aberto", "ffcv_remessa\ffcv_popup_aberto.png",
    "ffcv_dropdown_tipo", "ffcv_remessa\ffcv_dropdown_tipo.png")
for _, origem in imagensFfcv {
    FileCopy(A_ScriptDir "\..\..\assets\" origem
        , pastaImagemProbe "\" NomeDoAsset(origem), 1)
}

telaPopup := ""
falhou := false

try {
    ; Toda imagem declarada precisa resolver: um caminho que so existe em source
    ; quebra o pacote, e um que so existe em distribuicao quebra a rodada.
    chavesImagem := [
        "lista_valores", "dados_controles", "campo_tipo",
        "remessa_criada", "conta_inserida",
        "erro_conta_aberta", "erro_campo_obrigatorio", "erro_conta_ja_inclusa",
        "erro_fora_do_filtro", "erro_conta_outra_remessa",
        "erro_conta_remessa_conflitante", "erro_tipo_diferente_remessa",
        "sinal", "campo_conta", "popup_aberto",
        "dropdown_tipo",
        "competencia_formulario", "competencia_descricao", "competencia_campo"
    ]
    FileCopy(A_ScriptDir "\..\..\assets\mv\mv_consulta_habilitada.png"
        , pastaImagemProbe "\mv_consulta_habilitada.png", 1)
    FileCopy(A_ScriptDir "\..\..\assets\mv\mv_consulta_sem_registros.png"
        , pastaImagemProbe "\mv_consulta_sem_registros.png", 1)
    if !FileExist(CaminhoImagemMv("consulta_habilitada"))
        throw Error("Imagem compartilhada da consulta habilitada nao resolvida")
    if !FileExist(CaminhoImagemMv("consulta_sem_registros"))
        throw Error("Imagem compartilhada de consulta sem registros nao resolvida")
    for chaveImagem in chavesImagem {
        if !FileExist(CaminhoImagemFfcvRemessa(chaveImagem))
            throw Error("Imagem nao resolvida: " chaveImagem)
    }
    imagemDesconhecidaCapturada := false
    try {
        CaminhoImagemFfcvRemessa("inexistente")
    } catch ValueError as erro {
        imagemDesconhecidaCapturada := true
        if (erro.What != "CaminhoImagemFfcvRemessa" || erro.Extra != "inexistente"
            || !InStr(erro.Message, "remessa desconhecida"))
            throw Error("Recusa da imagem desconhecida perdeu o contexto")
    }
    if !imagemDesconhecidaCapturada
        throw Error("CaminhoImagemFfcvRemessa aceitou nome inexistente")

    nomeNaoTextualCapturado := false
    try {
        CaminhoImagemFfcvRemessa(42)
    } catch ValueError as erro {
        nomeNaoTextualCapturado := true
        if (erro.What != "CaminhoImagemFfcvRemessa" || erro.Extra != 42
            || !InStr(erro.Message, "recebido: 42"))
            throw Error("Nome nao textual perdeu o contexto da recusa")
    }
    if !nomeNaoTextualCapturado
        throw Error("CaminhoImagemFfcvRemessa aceitou nome nao textual")

    ; Entrada aceita.
    if !ValidarInsercaoRemessa("123", "", "", "ambulatorio", ["123456"], false)
        throw Error("Entrada valida foi recusada")
    if !ValidarInsercaoRemessa("123", "01/2026", "456789", "emergencia", ["123456"], true)
        throw Error("Entrada valida com competencia, remessa e impressao foi recusada")
    if !ValidarDesvinculacao("123", "", "456789")
        throw Error("Desvinculacao valida foi recusada")

    ; Entrada recusada antes de o MV ser tocado.
    EsperarValueError(() => ValidarInsercaoRemessa("12a", "", "", "ambulatorio", ["123456"]
        , false), "convenio com letra")
    EsperarValueError(() => ValidarInsercaoRemessa("", "", "", "ambulatorio", ["123456"]
        , false), "convenio vazio")
    EsperarValueError(() => ValidarInsercaoRemessa("123", "2026", "", "ambulatorio"
        , ["123456"], false), "competencia fora de mm/aaaa")
    ; A competencia e so mes e ano: dd/mm/aaaa tem o dia a mais e nao entra.
    EsperarValueError(() => ValidarInsercaoRemessa("123", "01/10/2026", "", "ambulatorio"
        , ["123456"], false), "competencia com dia")
    if !CompetenciaValida("10/2026")
        throw Error("mm/aaaa deveria passar na competencia")
    EsperarValueError(() => ValidarInsercaoRemessa("123", "", "abc", "ambulatorio"
        , ["123456"], false), "remessa com letra")
    EsperarValueErrorContexto(() => ValidarInsercaoRemessa("123", "", "12345", "ambulatorio"
        , ["123456"], false), "no mínimo " Configuracao.DigitosRemessaMin " dígitos"
        , "ValidarInsercaoRemessa", "12345")
    EsperarValueErrorContexto(() => ValidarDesvinculacao("123", "", "12345")
        , "no mínimo " Configuracao.DigitosRemessaMin " dígitos", "ValidarDesvinculacao", "12345")
    EsperarValueError(() => ValidarInsercaoRemessa("123", "", "", "ambulatorial"
        , ["123456"], false), "tipo com acento")
    EsperarValueError(() => ValidarInsercaoRemessa("123", "", "", "ambulatorio"
        , [], false), "lista de contas vazia")
    EsperarValueError(() => ValidarInsercaoRemessa("123", "", "", "ambulatorio"
        , "123456", false), "contas fora de lista")
    EsperarValueError(() => ValidarInsercaoRemessa("123", "", "", "ambulatorio"
        , ["123"], false), "conta curta demais")

    ; Os quatro ClassNN do campo de conta. Duas combinações repetem o mesmo
    ; nome, e é essa repetição que faz o campo ser escolhido por estado.
    seRemessa := CamposDaRemessa("456789", false)
    seCompetencia := CamposDaRemessa("456789", true)
    novaRemessa := CamposDaRemessa("", false)
    novaCompetencia := CamposDaRemessa("", true)
    if (seRemessa["conta"] != "Edit2" || seCompetencia["conta"] != "Edit3"
        || novaRemessa["conta"] != "Edit3" || novaCompetencia["conta"] != "Edit4")
        throw Error("Campo de conta divergente da tabela das quatro combinacoes")
    ; A competencia e sempre Edit3: ela nao faz parte da tabela de combinacoes,
    ; e e o que impede o texto de ir para Edit2 quando nao ha competencia.
    if (FFCV_REMESSA_CAMPO_COMPETENCIA != "Edit3")
        throw Error("Competencia deixou de ser sempre Edit3")
    if (seRemessa["data"] != "Edit2" || seCompetencia["data"] != "Edit3")
        throw Error("Campo de data divergente da combinacao de competencia")
    if (novaRemessa["tipo"] != "Edit3" || novaCompetencia["tipo"] != "Edit4")
        throw Error("Campo de tipo divergente da combinacao de competencia")

    ; O mes por extenso sai da competencia: 11/2026 vira NOVEMBRO, e o acento
    ; vai como esta, que e o que a Descricao da Fatura espera.
    if (NomeDoMesDaCompetencia("11/2026") != "NOVEMBRO")
        throw Error("Competencia 11/2026 nao virou NOVEMBRO")
    if (NomeDoMesDaCompetencia("03/2027") != "MARÇO")
        throw Error("Competencia 03/2027 nao virou MARÇO")
    if (NomeDoMesDaCompetencia("01/2026") != "JANEIRO"
        || NomeDoMesDaCompetencia("12/2026") != "DEZEMBRO")
        throw Error("Primeiro ou ultimo mes do ano divergiu do nome por extenso")
    ; Mes 00 e 13 nao tem nome: o MV aceitaria a descricao errada em silencio.
    for competenciaInvalida in ["00/2026", "13/2026"]
        EsperarValueErrorContexto(() => NomeDoMesDaCompetencia(competenciaInvalida)
            , "Competência sem mês de 01 a 12", "NomeDoMesDaCompetencia", competenciaInvalida)

    ; As sete recusas conhecidas, cada uma com o arquivo que a prova.
    reconhecimento := ImagensErroConta()
    if (reconhecimento.Count != 7)
        throw Error("Quantidade de recusas conhecidas diverge de sete")
    for chaveErro, caminhoErro in reconhecimento {
        if !FileExist(caminhoErro)
            throw Error("Recusa sem imagem resolvida: " chaveErro)
    }

    ; Com a imagem de uma recusa na tela, a classificacao devolve aquela chave.
    tela := Gui("+ToolWindow", "Praxis Probe Erro FFCV")
    tela.BackColor := "0xFFFFFF"
    tela.AddPicture("", pastaImagemProbe "\erro_conta_ja_inclusa.png")
    tela.Show("w420 h220")
    telaPopup := "ahk_id " tela.Hwnd
    TrazerAFrente(telaPopup, Configuracao.TimeoutControleMs)
    if (ClassificarErroConta(telaPopup) != "ja_inclusa")
        throw Error("A imagem exibida na janela sintetica nao foi classificada")
    tela.Destroy()
    telaPopup := ""

    tela := Gui("+ToolWindow", "Praxis Probe Erro FFCV Remessa Conflitante")
    tela.BackColor := "0xFFFFFF"
    tela.AddPicture("", pastaImagemProbe "\erro_conta_remessa_conflitante.png")
    tela.Show("w420 h220")
    telaPopup := "ahk_id " tela.Hwnd
    TrazerAFrente(telaPopup, Configuracao.TimeoutControleMs)
    if (ClassificarErroConta(telaPopup) != "remessa_conflitante")
        throw Error("A imagem da remessa conflitante nao foi classificada")
    tela.Destroy()
    telaPopup := ""

    tela := Gui("+ToolWindow", "Praxis Probe Erro FFCV Tipo Diferente")
    tela.BackColor := "0xFFFFFF"
    tela.AddPicture("", pastaImagemProbe "\erro_tipo_diferente_remessa.png")
    tela.Show("w420 h220")
    telaPopup := "ahk_id " tela.Hwnd
    TrazerAFrente(telaPopup, Configuracao.TimeoutControleMs)
    if (ClassificarErroConta(telaPopup) != "tipo_diferente")
        throw Error("A imagem do tipo diferente nao foi classificada")
    tela.Destroy()
    telaPopup := ""

    ; O que cada recusa significa: o popup de erro exige acao, o aviso so avisa, e
    ; os dois levels existen. A tabela mora aqui e nao no macro porque a chave e o
    ; vocabulario da tela — e o nivel nao e escolha de quem consome o resultado.
    if (RecusaDaConta("ja_inclusa")["nivel"] != Configuracao.NivelItemAviso)
        throw Error("A recusa ja_inclusa deveria ser aviso")
    for chaveErro in ["conta_aberta", "fora_do_filtro", "outra_remessa", "remessa_conflitante", "tipo_diferente"] {
        if (RecusaDaConta(chaveErro)["nivel"] != Configuracao.NivelItemExigeAcao)
            throw Error("A recusa " chaveErro " deveria exigir acao")
    }
    ; Toda recusa da tabela precisa ter imagem, e o texto nao pode vir vazio: e o
    ; que o operador le.
    for chaveErro in ["ja_inclusa", "conta_aberta", "fora_do_filtro", "outra_remessa", "remessa_conflitante", "tipo_diferente"] {
        recusa := RecusaDaConta(chaveErro)
        if !reconhecimento.Has(chaveErro)
            throw Error("Recusa sem imagem: " chaveErro)
        if (Trim(recusa["texto"]) = "")
            throw Error("Recusa sem texto: " chaveErro)
    }
    recusaRemessaConflitante := RecusaDaConta("remessa_conflitante")
    if (recusaRemessaConflitante["texto"] != "a conta já consta nesta remessa ou em outra remessa")
        throw Error("Descricao da remessa conflitante divergiu")
    ; `campo_vazio` nao vira item: a tela reenvia a conta e so vira fatal quando
    ; o reenvio estoura, entao ela nao pode estar na tabela de itens.
    campoVazioRecusado := false
    try {
        RecusaDaConta("campo_vazio")
    } catch ValueError {
        campoVazioRecusado := true
    }
    if !campoVazioRecusado
        throw Error("campo_vazio nao deveria virar item: a tela reenvia a conta")
    recusaInexistenteRecusada := false
    try {
        RecusaDaConta("inexistente")
    } catch ValueError {
        recusaInexistenteRecusada := true
    }
    if !recusaInexistenteRecusada
        throw Error("Recusa fora do contrato passou sem erro")

    ; Popup sem nenhuma das sete imagens e modal inesperado: fatal (1.3).
    telaVazia := Gui("+ToolWindow", "Praxis Probe Erro FFCV Vazio")
    telaVazia.BackColor := "0xFFFFFF"
    telaVazia.Show("w420 h220")
    janelaVazia := "ahk_id " telaVazia.Hwnd
    TrazerAFrente(janelaVazia, Configuracao.TimeoutControleMs)
    popupDesconhecido := false
    try {
        ClassificarErroConta(janelaVazia)
    } catch ErroFatal {
        popupDesconhecido := true
    }
    telaVazia.Destroy()
    if !popupDesconhecido
        throw Error("Popup sem recusa conhecida foi aceito em silencio")

    FileAppend("OK: ffcv_remessa_auxiliares`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    RegistrarFalhaProbe(erro)
} finally {
    ; A pasta dos assets inteira, recursiva: apagar os PNG por nome deixava a
    ; pasta vazia dentro do repositório, e a lista de nomes quebra a cada
    ; renome de imagem (1.54).
    if DirExist(pastaImagemProbe)
        DirDelete(pastaImagemProbe, true)
    if (telaPopup != "" && WinExist(telaPopup))
        try WinClose(telaPopup)
}

ExitApp(falhou ? 1 : 0)

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: ffcv_remessa_auxiliares`n" detalhe "`n", probe_marcador, "UTF-8")
}
