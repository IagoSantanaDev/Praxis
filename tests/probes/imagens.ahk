#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\imagens.ahk

probe_marcador := A_Temp "\Praxis\imagens-" A_ScriptHwnd ".txt"
probe_pasta := A_Temp "\Praxis-imagens-" DllCall("GetCurrentProcessId") "-" A_TickCount
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
raiz := ObterCaminhoCompleto(A_ScriptDir "\..\..")
janelaTeste := Gui("+ToolWindow", "Praxis Probe Imagens")
imagemConsulta := ResolverCaminhoImagem([raiz "\assets\mv\mv_consulta.png"])
imagemSalvou := ResolverCaminhoImagem([raiz "\assets\mv\mv_salvo.png"])
; A imagem mora na faixa da base da janela (h100): a regra de busca que este
; probe antecipa so procura ali.
controleImagem := janelaTeste.AddPicture("x20 y66", imagemConsulta)
; Janela separada para os testes de confirmacao atrasada: a janela do
; AguardarImagem acima ja esta em uso. As duas imagens ficam na faixa da base
; de uma janela de 200 px (y >= 166), pela mesma razao.
janelaImagem := Gui("+ToolWindow", "Praxis Probe Clique Engolido")
controleImagemEngolido := janelaImagem.AddPicture("x20 y166", imagemConsulta)
controleImagemEngolido.Visible := false
controleImagemAposCliqueIncerto := janelaImagem.AddPicture("x20 y182", imagemSalvou)
controleImagemAposCliqueIncerto.Visible := false
; Fixture da busca com paleta deslocada: a mesma captura em um PC com luz
; noturna. O layout nao mudou; so a cor.
imagemEvento := ResolverCaminhoImagem([raiz "\assets\tiss_xml\tiss_log_evento.png"])
imagemPaletaDeslocada := ResolverCaminhoImagem([raiz "\tests\probes\fixtures\tiss_log_evento_paleta_deslocada.png"])
janelaFixture := Gui("+ToolWindow", "Praxis Probe Paleta Deslocada")
; A imagem mora na area maior (y33 a y253): a regra de busca so procura ali.
janelaFixture.AddPicture("x0 y40", imagemPaletaDeslocada)
; C3/C4: imagem no topo (fora da faixa) e imagem dentro da area maior (y40). A
; primeira prova que a faixa restringe a busca; a segunda, que a lista usa uma
; regiao por imagem.
janelaForaFaixa := Gui("+ToolWindow", "Praxis Probe Fora da Faixa")
janelaForaFaixa.AddPicture("x20 y20", imagemConsulta)
janelaForaFaixa.AddPicture("x0 y40", imagemEvento)
; C13: nenhuma das duas imagens aparece, e a linha de prazo precisa nomear a
; regiao de cada uma: a primeira restrita, a segunda com ancora client.
janelaListaSemImagem := Gui("+ToolWindow", "Praxis Probe Lista Sem Imagem")

try {
    janelaTeste.Show("w400 h100")
    janela := "ahk_id " janelaTeste.Hwnd
    if !IniciarExecucao("imagens_probe")
        throw Error("Nao iniciou execucao de probe")
    IniciarRegistroNaPasta(probe_pasta)

    try {
        CaminhoImagemMv("registro_salvou")
        throw Error("CaminhoImagemMv ainda expoe o slot sem consumidor registro_salvou")
    } catch ValueError as erro {
        if (erro.What != "CaminhoImagemMv" || erro.Extra != "registro_salvou")
            throw Error("Slot removido nao foi recusado com o contexto esperado")
    } catch ErroFatal as erro {
        throw Error("CaminhoImagemMv ainda resolve o slot removido: " erro.Message)
    }

    tipoNaoTextualCapturado := false
    try {
        CaminhoImagemMv(123)
    } catch ValueError as erro {
        tipoNaoTextualCapturado := true
        if (erro.Message != "Imagem do MV desconhecida"
            || erro.What != "CaminhoImagemMv" || erro.Extra != 123)
            throw Error("Tipo de imagem nao textual perdeu o contexto")
    }
    if !tipoNaoTextualCapturado
        throw Error("CaminhoImagemMv aceitou um tipo nao textual")

    modoPixelAnterior := CoordMode("Pixel", "Screen")
    if (AguardarImagem(janela, [imagemConsulta], 1000) != 1)
        throw Error("ImageSearch nao encontrou a imagem exibida na GUI sintetica")
    if (A_CoordModePixel != "Screen")
        throw Error("AguardarImagem nao restaurou CoordMode Pixel")
    conteudo := FileRead(CaminhoLogAtual(), "UTF-8")
    if !LinhaTecnica(conteudo, "imagem"
        , "arquivo=mv_consulta.png.*desfecho=achou.*indice=1.*prova=imagem:mv_consulta.png")
        throw Error("Imagem achada nao gravou arquivo, indice e prova: " conteudo)
    if !LinhaTecnica(conteudo, "imagem"
        , "arquivo=mv_consulta.png.*desfecho=achou.*regiao=0,62,404,100")
        throw Error("Imagem achada nao gravou a regiao usada: " conteudo)

    if (AguardarImagem(janela, [imagemSalvou], 60) != 0)
        throw Error("AguardarImagem deveria retornar 0 no timeout sem correspondencia")
    if (A_CoordModePixel != "Screen")
        throw Error("AguardarImagem nao restaurou CoordMode Pixel apos timeout")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "imagem"
        , "arquivo=mv_salvo.png.*desfecho=prazo.*prova=nenhuma")
        throw Error("Espera que venceu o prazo nao gravou desfecho=prazo")

    ; Sonda: prazo zero, imagem ausente, tudo dentro de um poll. Nao e uma
    ; espera, e a linha nao pode nascer — senao o laco de repeticao de clique
    ; enche o log.
    antesSonda := ContarLinhasTecnicas(FileRead(CaminhoLogAtual(), "UTF-8"), "imagem")
    inicioSonda := A_TickCount
    if (AguardarImagem(janela, [imagemSalvou], 0) != 0)
        throw Error("Sonda de prazo zero deveria devolver 0")
    decorrido := A_TickCount - inicioSonda
    if (decorrido > Configuracao.PollImagemMs)
        throw Error("A sonda passou de um poll (" decorrido " ms); o caso nao prova a regra")
    if (ContarLinhasTecnicas(FileRead(CaminhoLogAtual(), "UTF-8"), "imagem") != antesSonda)
        throw Error("Sonda de imagem gravou linha, e nao devia")

    ; Arquivo ausente e falha de configuracao, nao espera — e grava sempre.
    ausenteTentado := false
    try AguardarImagem(janela, [A_Temp "\Praxis\imagem_inexistente.png"], 100)
    catch ErroFatal
        ausenteTentado := true
    if !ausenteTentado
        throw Error("AguardarImagem aceitou caminho de imagem ausente")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "imagem"
        , "arquivo=imagem_inexistente.png.*desfecho=arquivo_ausente.*prova=nenhuma")
        throw Error("Arquivo de imagem ausente nao gravou desfecho")
    if RegExMatch(FileRead(CaminhoLogAtual(), "UTF-8")
        , "m)^\[\d{2}:\d{2}:\d{2}\] MV: imagem\..*arquivo=imagem_inexistente\.png.*regiao=")
        throw Error("Arquivo de imagem ausente gravou regiao, mas a busca nao aconteceu")

    ; ─── Opcoes de busca: variacao de cor ────────────────────────────────────
    ; A fixture e a mesma captura de tela com a paleta deslocada como a de um
    ; PC com luz noturna: 40 no azul e 10 no vermelho e no verde. O layout e o
    ; mesmo pixel a pixel; so a cor mudou. A busca exata — variacao zero, como
    ; o projeto fazia — reprova, e e essa a falha que o operador via.
    ; Navy (000066) e preto (000000) estao a 102 por canal: uma variacao que
    ; alcance essa distancia faria uma imagem casar com o texto da outra.
    if (Configuracao.ImagemVariacao < 1 || Configuracao.ImagemVariacao >= 102)
        throw Error("ImagemVariacao fora da faixa util: " Configuracao.ImagemVariacao)

    ; O fundo curinga e declarado so nas cinco capturas de rotulo navy/cinza.
    ; Fora delas o fundo continua na comparacao: e o que prova que a area e a
    ; esperada.
    imagensComFundoCuringa := ["tiss_log_evento.png", "tela_tiss.png", "tiss_xml_gerado.png"
        , "ffcv_popup_aberto.png", "log_erro.png"]
    if (Configuracao.TransparenciaImagem.Count != imagensComFundoCuringa.Length)
        throw Error("TransparenciaImagem tem " Configuracao.TransparenciaImagem.Count
            " imagem(ns); o esperado e " imagensComFundoCuringa.Length)
    for nomeImagem in imagensComFundoCuringa {
        if !Configuracao.TransparenciaImagem.Has(nomeImagem)
            throw Error("TransparenciaImagem nao declara o fundo de " nomeImagem)
    }
    if !InStr(OpcoesBuscaImagem(imagemEvento), " *TransC0C0C0 ")
        throw Error("OpcoesBuscaImagem nao aplica o fundo curinga declarado: " OpcoesBuscaImagem(imagemEvento))
    if InStr(OpcoesBuscaImagem(imagemConsulta), "*Trans")
        throw Error("OpcoesBuscaImagem aplicou fundo curinga a imagem que nao declara um")

    janelaFixture.Show("w200 h60")
    idFixture := "ahk_id " janelaFixture.Hwnd
    CoordMode("Pixel", "Client")
    try {
        if !TrazerAFrente(idFixture, Configuracao.TimeoutControleMs)
            throw Error("A fixture de paleta deslocada nao pode ir para frente")
        WinGetClientPos(&_, &_, &larguraFixture, &alturaFixture, idFixture)
        if ImageSearch(&_, &_, 0, 0, larguraFixture, alturaFixture, imagemEvento)
            throw Error("A busca exata casou a fixture com a paleta deslocada; o caso nao prova nada")
        if (AguardarImagem(idFixture, [imagemEvento], 1000) != 1)
            throw Error("AguardarImagem nao tolerou o deslocamento de paleta que a fixture simula")
        if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "imagem"
            , "arquivo=tiss_log_evento.png.*desfecho=achou.*regiao=0,33,989,253")
            throw Error("Imagem da area maior nao gravou regiao=0,33,989,253")
    } finally CoordMode("Pixel", "Screen")

    ; ─── Regiao de busca declarada ───────────────────────────────────────────
    ; A altura e os limites X vem da configuracao: base usa H-altura ate H,
    ; topo usa y ate y+altura, e limites X declarados sao absolutos.
    alturaFaixa := Configuracao.RegiaoImagem["mv_consulta.png"]["altura"]
    faixa := RegiaoBuscaImagem("mv_consulta.png", [0, 0, 1000, 300])
    if !MesmoRetangulo(faixa, [0, 300 - alturaFaixa, 404, 300])
        throw Error("RegiaoBuscaImagem nao ancorou a faixa na base: " JoinTextos(faixa, ","))
    faixaCurta := RegiaoBuscaImagem("mv_consulta.png", [0, 0, 200, 10])
    if !MesmoRetangulo(faixaCurta, [0, 0, 404, 10])
        throw Error("RegiaoBuscaImagem deixou o topo negativo: " JoinTextos(faixaCurta, ","))
    ; X finais mantem as medidas aprovadas mesmo quando o Client e mais largo.
    barra := RegiaoBuscaImagem("mv_consulta.png", [0, 0, 1366, 677])
    if !MesmoRetangulo(barra, [0, 639, 404, 677])
        throw Error("RegiaoBuscaImagem nao reproduziu a barra inferior medida: " JoinTextos(barra, ","))
    sinal := RegiaoBuscaImagem("ffcv_remessa_sinal.png", [0, 0, 1366, 677])
    if !MesmoRetangulo(sinal, [8, 134, 386, 248])
        throw Error("RegiaoBuscaImagem nao reproduziu o grid de remessas medido: " JoinTextos(sinal, ","))
    sinalLargo := RegiaoBuscaImagem("ffcv_remessa_sinal.png", [0, 0, 500, 500])
    if !MesmoRetangulo(sinalLargo, [8, 134, 386, 248])
        throw Error("O limite horizontal absoluto do grid mudou com a largura do Client: " JoinTextos(sinalLargo, ","))
    areaMaior := RegiaoBuscaImagem("tiss_log_evento.png", [0, 0, 1366, 677])
    if !MesmoRetangulo(areaMaior, [0, 33, 989, 253])
        throw Error("RegiaoBuscaImagem nao reproduziu a area maior medida: " JoinTextos(areaMaior, ","))
    regraSinalAnterior := Configuracao.RegiaoImagem["ffcv_remessa_sinal.png"]
    Configuracao.RegiaoImagem["ffcv_remessa_sinal.png"] := Map("retangulo", [13, 170, 362, 242])
    retanguloLegado := RegiaoBuscaImagem("ffcv_remessa_sinal.png", [0, 0, 1366, 677])
    Configuracao.RegiaoImagem["ffcv_remessa_sinal.png"] := regraSinalAnterior
    if !MesmoRetangulo(retanguloLegado, [13, 170, 362, 242])
        throw Error("RegiaoBuscaImagem deixou de aceitar o descritor legado retangulo")
    if (RegiaoBuscaImagem("mv_modal_erro.png", [0, 0, 500, 500]) != 0)
        throw Error("Imagem com ancora client nao devolveu 0")
    if (RegiaoBuscaImagem("arquivo_sem_regiao.png", [0, 0, 500, 500]) != 0)
        throw Error("Imagem sem regiao nao devolveu 0")

    ; A imagem no topo do client nao esta na faixa: a busca restrita nao a acha.
    janelaForaFaixa.Show("w400 h300")
    idForaFaixa := "ahk_id " janelaForaFaixa.Hwnd
    if !TrazerAFrente(idForaFaixa, Configuracao.TimeoutControleMs)
        throw Error("A janela fora da faixa nao pode ir para frente")
    if (AguardarImagem(idForaFaixa, [imagemConsulta], 300) != 0)
        throw Error("AguardarImagem achou imagem fora da faixa declarada")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "imagem"
        , "arquivo=mv_consulta.png.*desfecho=prazo.*prova=nenhuma")
        throw Error("A busca restrita que venceu o prazo nao gravou desfecho=prazo")

    ; Na mesma janela, a lista usa a regiao de cada imagem: mv_consulta continua
    ; restrita a faixa (nao achada) e tiss_log_evento procura na area maior e e
    ; achada em y40.
    if (AguardarImagem(idForaFaixa, [imagemConsulta, imagemEvento], 1000) != 2)
        throw Error("A busca por lista nao usou a regiao de cada imagem")

    ; Lista sem nenhuma imagem achada: o prazo grava uma regiao por imagem, na
    ; ordem de `arquivo`, separadas por ";".
    janelaListaSemImagem.Show("w400 h300")
    idListaSemImagem := "ahk_id " janelaListaSemImagem.Hwnd
    if !TrazerAFrente(idListaSemImagem, Configuracao.TimeoutControleMs)
        throw Error("A janela da lista sem imagem nao pode ir para frente")
    if (AguardarImagem(idListaSemImagem, [imagemConsulta, imagemEvento], 300) != 0)
        throw Error("A lista sem imagem nao devolveu 0")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "imagem"
        , "arquivo=mv_consulta.png,tiss_log_evento.png.*desfecho=prazo.*regiao=0,262,404,300;0,33,989,253")
        throw Error("A linha de prazo em lista nao separou as regioes com ponto e virgula")

    erroCapturado := false
    try ResolverCaminhoImagem([A_Temp "\Praxis\imagem_inexistente.png"])
    catch ErroFatal
        erroCapturado := true
    if !erroCapturado
        throw Error("ResolverCaminhoImagem aceitou caminho ausente")

    ; ─── ClicarEConferir ────────────────────────────────────────────────────
    ; O ImageSearch exige a janela ativa, e o probe nao pode depender de foco
    ; herdado: o lambda traz a janela para frente, como o ClicarBotao faz.
    if !ClicarEConferir(janela, () => TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        , [imagemConsulta], 3000)
        throw Error("ClicarEConferir nao aceitou a imagem que ja estava na tela")

    ; O clique NAO e repetido, e este e o contrato, nao um detalhe de
    ; implementacao. Os passos que usam ClicarEConferir incluem SalvarRemessa,
    ; CriarRemessaNova, ExcluirRemessaVazia e AvancarBloco, e repetir o clique
    ; ali produz remessa duplicada, bloco pulado ou exclusao da remessa
    ; seguinte. A versao que repetia usava uma janela curta de verificacao por
    ; tentativa dentro de um prazo maior; hoje nao ha janela, o prazo do
    ; chamador e a espera unica pela imagem. Com prazo de 1500 ms, ela clicava
    ; duas vezes; aqui tem de clicar uma so.
    janelaImagem.Show("w400 h200")
    janelaImagemId := "ahk_id " janelaImagem.Hwnd

    ; A imagem nunca aparece: o passo para no prazo do chamador, e nao no prazo
    ; de uma tentativa. Uma espera que respeitasse so a janela curta
    ; reprovaria aqui em um quarto de segundo.
    inicio := A_TickCount
    probe_tentativas := 0
    if ClicarEConferir(janelaImagemId, () => ContarTentativas(janelaImagemId)
        , [imagemSalvou], 1500)
        throw Error("ClicarEConferir aceitou imagem que nunca aparece")
    decorrido := A_TickCount - inicio
    if (decorrido < 1500)
        throw Error("ClicarEConferir parou antes do prazo do chamador: " decorrido " ms")
    if (probe_tentativas != 1)
        throw Error("ClicarEConferir clicou " probe_tentativas
            " vez(es) sem confirmacao; o contrato e uma so")

    ; Um resultado incerto do comando nao cancela a espera: a tela pode ter
    ; aplicado a acao antes de ControlClick reportar falha.
    probe_tentativas := 0
    inicio := A_TickCount
    if !ClicarEConferir(janelaImagemId
        , () => AgendarImagemAposCliqueIncerto(janelaImagemId)
        , [imagemSalvou], 1500)
        throw Error("ClicarEConferir ignorou a imagem que apareceu apos retorno falso")
    decorrido := A_TickCount - inicio
    if (decorrido < 200)
        throw Error("ClicarEConferir aceitou antes da imagem atrasada: " decorrido " ms")
    if (probe_tentativas != 1)
        throw Error("ClicarEConferir repetiu o comando incerto: " probe_tentativas)
    controleImagemAposCliqueIncerto.Visible := false

    ; ─── Recuperacao de foco, janela sumida e foco recusado ───────────────
    ; A imagem e procurada na area client da janela **ativa**: uma tela que
    ; saiu da frente nao tem imagem a procurar. Antes disso a espera era
    ; lida como "sem foco" e lancava, matando o lote por foco — foi o que
    ; fechou o `baixa_fluxo`, que esperava a falha de `SalvarBaixa` e recebia
    ; a de `AguardarImagem`.
    janelaRival := Gui("+ToolWindow", "Praxis Probe Rival")
    janelaRival.Show("w200 h100")
    WinActivate("ahk_id " janelaRival.Hwnd)
    Sleep(100)
    if WinActive(janela)
        throw Error("A janela rival nao ficou na frente; o caso de foco nao mede nada")
    if (AguardarImagem(janela, [imagemConsulta], 1000) != 1)
        throw Error("AguardarImagem nao recuperou o foco da janela que saiu da frente")
    janelaRival.Destroy()

    ; A janela sumiu nao e falta de foco: devolve 0, como quando a imagem nao
    ; aparece no prazo, e quem chama nomeia a falha.
    janelaSumida := Gui("+ToolWindow", "Praxis Probe Sumida")
    janelaSumida.Show("w200 h100")
    idSumida := "ahk_id " janelaSumida.Hwnd
    janelaSumida.Destroy()
    if (AguardarImagem(idSumida, [imagemConsulta], 1000) != 0)
        throw Error("AguardarImagem nao devolveu 0 para uma janela que sumiu")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "imagem"
        , "arquivo=mv_consulta.png.*desfecho=sumiu.*prova=nenhuma")
        throw Error("Janela que sumiu nao gravou desfecho=sumiu")
    if RegExMatch(FileRead(CaminhoLogAtual(), "UTF-8")
        , "m)^\[\d{2}:\d{2}:\d{2}\] MV: imagem\..*arquivo=mv_consulta\.png.*desfecho=sumiu.*regiao=")
        throw Error("Janela que sumiu antes da medida inventou uma regiao")

    ; Um HWND de controle existe, mas nao pode ser ativado. AguardarImagem
    ; deve continuar tentando recuperar o foco ate o prazo antes de falhar.
    janelaRecusa := Gui("+ToolWindow", "Praxis Probe Recusa")
    controleRecusa := janelaRecusa.AddPicture("x20 y20", imagemConsulta)
    janelaRecusa.Show("w400 h100")
    idRecusa := "ahk_id " controleRecusa.Hwnd
    WinActivate(janela)
    Sleep(100)
    timeoutFocoMs := 700
    inicioRecusa := A_TickCount
    erroSemFoco := false
    try AguardarImagem(idRecusa, [imagemConsulta], timeoutFocoMs)
    catch ErroFatal as erro {
        erroSemFoco := true
        if (erro.What != "AguardarImagem")
            throw Error("A falha por foco recusado nao identificou AguardarImagem: " erro.What)
        if (erro.Message != Configuracao.TextoMvImagemEsperaSemFoco)
            throw Error("A falha por foco recusado nao trouxe o texto esperado: " erro.Message)
    }
    if !erroSemFoco
        throw Error("AguardarImagem aceitou uma janela que nao pode receber o foco")
    decorridoRecusa := A_TickCount - inicioRecusa
    if (decorridoRecusa < timeoutFocoMs)
        throw Error("AguardarImagem desistiu de recuperar o foco antes do prazo: " decorridoRecusa " ms")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "imagem"
        , "arquivo=mv_consulta.png.*desfecho=sem_foco.*prova=nenhuma")
        throw Error("Foco recusado nao gravou desfecho=sem_foco")
    if RegExMatch(FileRead(CaminhoLogAtual(), "UTF-8")
        , "m)^\[\d{2}:\d{2}:\d{2}\] MV: imagem\..*arquivo=mv_consulta\.png.*desfecho=sem_foco.*regiao=")
        throw Error("Foco recusado antes da medida inventou uma regiao")
    janelaRecusa.Destroy()

    FileAppend("OK: imagens`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    CoordMode("Pixel", modoPixelAnterior)
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao("ociosa")
    janelaImagem.Destroy()
    janelaFixture.Destroy()
    janelaForaFaixa.Destroy()
    janelaListaSemImagem.Destroy()
    janelaTeste.Destroy()
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

; O comando e contabilizado uma vez; sem a imagem, a espera deve chegar ao
; prazo sem repetir um clique potencialmente destrutivo.
ContarTentativas(janela) {
    global probe_tentativas
    probe_tentativas += 1
    TrazerAFrente(janela, Configuracao.TimeoutControleMs)
    return true
}

AgendarImagemAposCliqueIncerto(janela) {
    global probe_tentativas, controleImagemAposCliqueIncerto
    probe_tentativas += 1
    TrazerAFrente(janela, Configuracao.TimeoutControleMs)
    SetTimer(() => MostrarImagemAposCliqueIncerto(), -250)
    return false
}

MostrarImagemAposCliqueIncerto() {
    global controleImagemAposCliqueIncerto
    controleImagemAposCliqueIncerto.Visible := true
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: imagens")
ExitApp()

; Procura uma linha tecnica do tipo pedido e, dentro dela, o padrao. A ordem
; das chaves e a de percurso do Map, entao a asercao ancora no prefixo e
; procura os campos, nunca compara a linha inteira.
LinhaTecnica(conteudo, tipo, padrao) {
    return RegExMatch(conteudo, "m)^\[\d{2}:\d{2}:\d{2}\] MV: " tipo "\..*" padrao ".*$")
}

ContarLinhasTecnicas(conteudo, tipo) {
    total := 0, posicao := 1
    while RegExMatch(conteudo, "m)^\[\d{2}:\d{2}:\d{2}\] MV: " tipo "\."
        , &achado, posicao) {
        total += 1
        posicao := achado.Pos + StrLen(achado[0])
    }
    return total
}

MesmoRetangulo(a, b) {
    return a.Length = b.Length && a[1] = b[1] && a[2] = b[2] && a[3] = b[3] && a[4] = b[4]
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: imagens`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}