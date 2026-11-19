# AHK ImageSearch com timeout zero em GUI recém-exibida

## Contexto

Probe AutoHotkey exibe uma GUI sintética com um ícone e classifica a imagem logo em seguida.

## Causa

`AguardarImagem(..., 0)` faz uma varredura imediata. No probe, ela podia ocorrer antes de o ícone da GUI recém-exibida estar pronto para ImageSearch, gerando falso negativo.

## Solução

Usar timeout positivo compatível com a espera esperada da imagem. O caso falhou com `0` e passou com `Configuracao.TimeoutControleMs`.

## Prevenção

Reservar timeout zero para sondas intencionais de uma janela já pronta; após `.Show`, permitir tempo para a imagem ser encontrada.
