# Distribuição e release

## 1. Modelo de distribuição

O Praxis V3 usa distribuição portátil em arquivo ZIP, sem instalador. A pasta extraída pode ser colocada no compartilhamento de rede usado pelo setor e é aberta diretamente pelo executável.

A estratégia é manter a distribuição leve e previsível:
- sem `installer/` no build final;
- sem `config.ini` obrigatório;
- sem dependência de instalação de serviço ou registro do sistema;
- com `.exe`, documentos legais e arquivos de suporte organizados em pasta de execução.

O executável é **64-bit** e usa o WebView2 em modo *windowed*. O pacote final tem este conteúdo:

```
Praxis.exe
COPYRIGHT
LICENSE
NOTICE.md
Praxis-build-manifest.json
WebView2Loader/WebView2Loader-x64.dll
ImageSearch/envio_campo_conta.png
ImageSearch/envio_setor_atual.png
ImageSearch/envio_setor_envio.png
ImageSearch/erro_campo_obrigatorio.png
ImageSearch/erro_conta_aberta.png
ImageSearch/erro_conta_ja_inclusa.png
ImageSearch/erro_conta_outra_remessa.png
ImageSearch/erro_conta_remessa_conflitante.png
ImageSearch/erro_fora_do_filtro.png
ImageSearch/erro_tipo_diferente_remessa.png
ImageSearch/fechamento_campo_remessa.png
ImageSearch/fechamento_data_entrega.png
ImageSearch/fechamento_data_vencimento.png
ImageSearch/fechamento_lote_referencia.png
ImageSearch/ffcv_campo_conta.png
ImageSearch/ffcv_campo_tipo.png
ImageSearch/ffcv_competencia_campo.png
ImageSearch/ffcv_competencia_descricao.png
ImageSearch/ffcv_competencia_formulario.png
ImageSearch/mv_consulta_habilitada.png
ImageSearch/mv_consulta_sem_registros.png
ImageSearch/ffcv_dropdown_tipo.png
ImageSearch/ffcv_f10_sem_alteracao.png
ImageSearch/ffcv_foco_grid.png
ImageSearch/ffcv_popup_aberto.png
ImageSearch/ffcv_remessa_sinal.png
ImageSearch/log_erro.png
ImageSearch/tiss_log_evento.png
ImageSearch/mv_consulta.png
ImageSearch/mv_modal_aviso.png
ImageSearch/mv_modal_erro.png
ImageSearch/mv_modal_info.png
ImageSearch/mv_salvo.png
ImageSearch/tela_tiss.png
ImageSearch/tiss_codigo_cliente.png
ImageSearch/tiss_codigo_convenio.png
ImageSearch/tiss_regerar_lotes.png
ImageSearch/tiss_xml_gerado.png
ImageSearch/xml_gerado_sucesso.png
ImageSearch/xml_substituir.png
```

`ImageSearch/log_erro.png` e `ImageSearch/tiss_log_evento.png` sao imagens
distintas: a primeira pertence ao Fechamento de Remessa e a segunda ao TISS.

```
docs/
```

São **40 arquivos** de imagem em `ImageSearch/`, de **42 referências** de configuração: `mv_consulta.png` e `mv_salvo.png` são reutilizadas por telas diferentes e por isso aparecem uma vez cada. A lista vem dos blocos `arquivos.imagens_*` de `lib/base/configuracao.json`, campo `distribuicao`, e `tests/checks/distribuicao_imagens.py` cobra que ela continue igual — a lista desatualizou uma vez porque as imagens entraram em vários commits e o documento nunca acompanhou.

A versão tem **fonte única**: o parâmetro `-Version` do build. Dele saem as três saídas, sempre com o mesmo valor — o recurso do executável, o artefato embutido `praxis_versao` (que cobre o modo source, onde não há `.exe` para ler) e o `Praxis-build-manifest.json`. Não há `VERSION.txt` no pacote: era uma quarta cópia do mesmo número, sem nenhum consumidor no código.

`WebView2Loader-x64.dll` e as imagens usadas pelos fluxos ficam ao lado do executável, dentro de `WebView2Loader/` e `ImageSearch/`, e são cobertas pela verificação de integridade. **Não há `assets/baixa_documentos/`**: as imagens da tela de Baixa e as do Envio saem de `assets/mv/` e `assets/envio_documentos/`, as da tela de FFCV Remessa de `assets/ffcv_remessa/` (17 arquivos, a maior parte), as do TISS XML de `assets/tiss_xml/` e a do fechamento de `assets/fechar_remessa/`. As de `assets/mv/` servem a qualquer tela que reconheça esses estados — o registro salvo e os ícones de aviso, info e erro do modal. A interface HTML é embutida no `.exe` como Base64 UTF-8 e não tem entrada própria no manifesto de integridade, porque não existe em disco.

O Base64 embutido é emitido em **várias linhas concatenadas**, e não em um literal único. O motivo é um defeito medido deste build do compilador: um literal com mais de **65.521 caracteres na mesma linha** é aceito com código de saída `0`, mas não é embutido, e o executável falha ao carregar com `Missing """`. O mesmo artefato carrega normalmente em modo source, então o defeito é do compilador e não do artefato gerado. Ver a seção "Defeito conhecido do compilador" em `docs/THIRD_PARTY_NOTICES.md`.

O build resolve o compilador e o *base* do AutoHotkey nesta ordem: `-Ahk2ExePath`, depois `vendor/Ahk2Exe.exe`, depois o `PATH`; para o *base*, `-AutoHotkeyBasePath`, depois `vendor/AutoHotkey64.exe`. Os dois binários ficam versionados em `vendor/` para que toda máquina compile com o mesmo par. O *base* é obrigatório porque a bitness do executável sai do cabeçalho PE dele, não de um parâmetro do compilador.

### Código de saída do compilador não prova o artefato

O `Ahk2Exe.exe` deste repositório reporta sucesso mesmo quando descarta um literal longo (ver acima). Por isso a validação do pacote é feita **em runtime**, e não pelo resultado do build: um build que reporta sucesso ainda pode ter gerado um executável que não sobe. Feche a verificação com `Praxis.exe --integrity-check` devolvendo `0` e uma partida normal abrindo a janela.

## 2. Release manual

Existe **um único release fixo**, `portable` ("Praxis Portátil"), que é atualizado a cada versão. A versão fica registrada no `Praxis-build-manifest.json` dentro do ZIP; o nome do arquivo publicado é sempre `Praxis-Portable.zip`.

Recomendação:
- gerar artefatos locais sem publicar com `tools/build-praxis.ps1 -Version X.Y.Z`;
- publicar com `tools/publish-release.ps1 -Version X.Y.Z`, que executa o build, após autenticar a GitHub CLI (`gh auth login`);
- para publicar um ZIP já gerado, usar `tools/publish-release.ps1 -Version X.Y.Z -SkipBuild -AssetPath <arquivo.zip>`. O script confere o `Praxis-build-manifest.json` na raiz do ZIP: a versão deve corresponder ao parâmetro, o commit de origem ao `HEAD` e `sourceDirty` deve ser `false`;
- o script cria o release `portable` na primeira publicação e, nas seguintes, substitui o asset com `gh release upload --clobber`. Não crie um release novo por versão.

O build gera `dist/Praxis-X.Y.Z/distribution/`, `Praxis-build-manifest.json` e `Praxis-Portable-X.Y.Z.zip`. O executável contém a versão do build e o ícone de `assets/icon.ico`. A assinatura Authenticode do executável é opcional; para ela, informe `-CertificateThumbprint` e, se necessário, `-SignToolPath` ao build ou ao script de publicação. A assinatura RSA da política sempre é obrigatória. Builds de release exigem uma árvore Git limpa.

### Política de acesso e validade

`Praxis-build-manifest.json` inclui o objeto explícito `accessPolicy`, com
`blockedWindowsUsers` e `validUntil`. O manifesto inteiro é assinado com
RSA-2048/SHA-256; `Praxis-build-manifest.sig` acompanha o executável. Na partida
normal do EXE, manifesto ausente, assinatura inválida, usuário bloqueado ou
validade atingida resultam somente em `Acesso negado.`. Source segue disponível
para desenvolvimento, e `--integrity-check` continua disponível sem consultar
a política.

A política também é relida antes de cada execução de macro (EXE compilado). Se a
releitura falhar ou negar, o Praxis mostra `Acesso negado.` e fecha; macro em
andamento não é interrompido. Uma política reassinada passa a valer sem fechar o
Praxis.

A validade é inclusiva no bloqueio: a partir de 00:00 de `validUntil`, segundo
o relógio local do Windows, o EXE não abre. Atrasar o relógio local pode
contornar o prazo; proteção forte requer serviço de tempo confiável ou política
gerenciada. A assinatura também não impede rollback para um manifesto antigo
assinado nem substituição do executável.

Para criar a chave portátil uma vez, rode o gerador local:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\criar-chave-assinatura-manifesto.ps1
```

O script cria `Downloads\Praxis-policy-signing.pfx` protegido por senha
(mínimo 16 caracteres) e atualiza somente as constantes da chave pública em
`lib/infra/partida.ahk`, que o executável incorpora. O PFX é privado:
não o versione;
`.gitignore` ignora `*.pfx`. Você pode enviar o PFX à sua nuvem, mas mantenha a
senha fora dela e compartilhe-a somente com signatários autorizados. A senha é
digitada localmente no momento de gerar ou usar o PFX; não fica em código,
histórico de comandos nem no manifesto. Para usar outro caminho, informe
`-PfxPath` ao gerador, build ou assinador.

Para atualizar lista ou data sem recompilar, edite somente `accessPolicy` no
manifesto ao lado do EXE, preserve o restante do JSON e assine os bytes exatos:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\assinar-praxis-manifest.ps1 `
  -ManifestPath .\dist\Praxis-X.Y.Z\distribution\Praxis-build-manifest.json
```

O assinador pede a senha e grava `Praxis-build-manifest.sig` ao lado do
manifesto. O build também assina automaticamente. Manifesto e assinatura
precisam sempre ser distribuídos juntos; a chave pública precisa corresponder
ao PFX usado. Um PFX/senha incorretos fazem assinatura ou build falhar
explicitamente.

### Configuração compartilhada

`lib/base/configuracao.json` é a fonte de configuração operacional e do vocabulário
compartilhado com a UI. Após alterar esse arquivo, gere as saídas versionadas com
`tools/gerar-configuracao.ps1`; use `tools/gerar-configuracao.ps1 -Check` para conferir
se o módulo AHK e o bloco da UI continuam sincronizados. Não edite essas saídas
manualmente. A arquitetura atual centraliza os caminhos da aplicação na classe
`Configuracao` gerada, por meio de propriedades calculadas (`PastaTrabalho`,
`PastaLogs`, `PastaTemporarios`, `PastaAplicacao`, `CaminhoUi`,
`CaminhoLoaderDistribuicao`, `CaminhoLoaderSource` e `CaminhoLogIntegridade`).
O build executa esse check e falha se encontrar conteúdo desatualizado.

O `Praxis-build-manifest.json` é gerado e traz, além da lista de arquivos com SHA-256, o bloco `build` com `bitness`, e a versão e o SHA-256 do compilador, do *base* do AutoHotkey e da dependência externa de runtime. A versão do compilador é lida do próprio binário, nunca escrita à mão; `docs/THIRD_PARTY_NOTICES.md` é o documento narrativo e guarda o hash de conferência.

**Cobertura atual da integridade (2026-11-19):** o manifesto embutido no executável verifica os **47 arquivos estáticos** que o build monta no `distribution/`: `COPYRIGHT`, `LICENSE`, `NOTICE.md`, os três documentos de `docs/`, `WebView2Loader/WebView2Loader-x64.dll` e as 40 imagens em `ImageSearch/`. A lista é gerada pelo próprio build a partir do que ele copiou para o pacote, e não escrita à mão.

A verificação **não** cobre `Praxis.exe` (o hash do próprio alvo que o contém seria um ciclo) nem `Praxis-build-manifest.json`, que é gravado *depois* da lista ser calculada e por isso nunca figura nela. O manifesto tem proteção separada por assinatura RSA; a assinatura destacada também fica fora da allowlist. Isso valida origem e integridade dos bytes, não impede rollback para par antigo válido.

Fora do pacote, nada é verificado: a pasta `Logs/` de `Documents\Praxis` e qualquer arquivo que o usuário crie ao lado do executável são ignorados pela allowlist.

A cobertura é exercitada por `tests/probes/integridade_pacote.ahk`, que roda contra o pacote realmente gerado: confere o **formato** da allowlist (as chaves esperadas presentes, o EXE e o manifesto ausentes, hashes de 64 hexadecimais, caminhos dentro da base) e o **comportamento** (cópia íntegra passa; remoção ou alteração de cada imagem gera a falha correspondente; arquivo removido e byte acrescentado também são detectados). Feche a validação de release com esse probe e com `Praxis.exe --integrity-check`.

## 3. Atualização em rede

Quando a distribuição for compartilhada em pasta de rede:
- avisar os usuários antes da atualização;
- fechar o aplicativo em execução;
- extrair a nova pasta por cima da versão anterior;
- manter o aviso de que o Windows pode bloquear a substituição do executável caso ele esteja em uso.

## 4. Assinatura opcional

A assinatura do executável é opcional e não deve ser tratada como requisito de funcionamento.

A política do projeto é:
- a assinatura pode ser usada quando houver certificado disponível;
- a assinatura não deve ser exigida para que o app funcione no ambiente interno;
- a presença do SmartScreen não deve ser confundida com falha funcional do sistema.

## 5. Artefatos esperados

A pasta de distribuição deve incluir, no mínimo:
- executável principal;
- arquivos de suporte da UI;
- documentações legais e operacionais;
- manifesto de build, quando houver;
- recursos obrigatórios para execução sem fonte.

## 6. Verificação de integridade em runtime

O executável embutido no pacote traz um manifesto com o SHA-256 dos arquivos externos de que
precisa para executar. A verificação é feita pelo próprio `Praxis.exe`, com Windows CNG
(`bcrypt.dll`), sem `certutil`, sem shell e sem arquivo temporário. Ela roda **antes** de qualquer
outra coisa na partida: com o Praxis servido pela rede, um arquivo alterado é risco real, e se a
integridade falhar nada mais roda.

Na implementação atual, o manifesto embutido confere os 45 arquivos estáticos descritos na
seção 2: `COPYRIGHT`, `LICENSE`, `NOTICE.md`, os três documentos de `docs/`,
`WebView2Loader\WebView2Loader-x64.dll` e as 38 imagens em `ImageSearch\`. O executável e `Praxis-build-manifest.json` não são
conferidos em runtime; os arquivos acrescentados depois da geração do pacote também ficam fora da
allowlist.

O PC de destino não precisa ter AutoHotkey instalado.

### 6.1 Modo de linha de comando

```text
Praxis.exe --integrity-check
```

Não abre interface. Devolve o resultado pelo código de saída:

| Código | Significado |
|---|---|
| `0` | Integridade intacta. |
| `70` | Recurso ausente, alterado ou ilegível. Registra a falha em `Documentos\Praxis\Logs\integridade.txt` e não mostra caixa de diálogo. |
| `2` | Modo não suportado (executado a partir do código-fonte) **ou** argumento desconhecido. No caso de fonte, nada é gravado. |

A pasta do log é criada **apenas** no ramo de falha. Quando o `--integrity-check` é executado a
partir do código-fonte, a resposta é `2` sem gravar log e sem diálogo: recusar o modo não é a
mesma coisa que reprovar a integridade, e o arquivo continua sendo o registro de integridade
reprovada, e nada mais.

Qualquer outro argumento é recusado com erro claro e saída `2`, em vez de abrir a interface e
deixar quem chamou pensar que a checagem rodou.

### 6.2 Integridade na partida normal

Na execução normal do modo compilado, a verificação é o **primeiro** passo da partida. Se algo
falhar, o Praxis mostra uma caixa de diálogo com a lista de falhas e o que fazer, e sai com
código `70`.

Duas condições são tratadas como falha de partida antes mesmo de conferir arquivo por arquivo:
manifesto de integridade **ausente** no executável e manifesto **vazio**. Ambas indicam um build
que não gerou a allowlist, e um pacote com allowlist vazia não é um pacote íntegro — é um
executável que pode ter sido adulterado.

### 6.3 Como ler o log de falha

O arquivo `Documentos\Praxis\Logs\integridade.txt` é anexado a cada falha (append), com cabeçalho
datado. Cada linha usa o mesmo formato do log por macro:

```text
<caminho relativo ao pacote> | <motivo>
```

O motivo é `ausente`, `divergente` ou `ilegivel`. Quando o motivo é `divergente`, a linha traz
os dois hashes:

```text
WebView2Loader\WebView2Loader-x64.dll | divergente (esperado fb2c805c…, obtido 1a2b3c…)
```

O caminho gravado é sempre **relativo** ao pacote. Nenhum caminho absoluto de máquina e nenhum
dado de macro, conta ou protocolo é gravado. Ver também `docs/PRIVACY_LGPD.md`.

### 6.4 Quando a falha não é de integridade

Falhas de partida que não são integridade — pasta de trabalho não pôde ser criada, interface
ausente, `WebView2Loader` não encontrado, interface não respondeu em 60 segundos — mostram caixa
de diálogo com a causa e o que fazer, e saem com código `1`, **sem** gravar log em disco. O arquivo
`integridade.txt` continua sendo o registro de integridade reprovada, e o nome do arquivo
continua dizendo a verdade.

O texto da caixa é montado por `DescreverErroPartida`, em `lib/infra/partida.ahk`. Ele é montado
para o operador do MV, não para quem lê stack: aparece a causa, a função de origem, o símbolo
quando o AutoHotkey é quem lançou, e o par arquivo/linha para o defeito ficar localizável. Se o
valor capturado não for um erro do AutoHotkey, a caixa diz apenas o tipo e o valor
(`Falha inesperada na partida: Integer 42`) e não tenta converter o objeto — desde `50c8e4d`, uma
tentativa de conversão lançava um segundo erro dentro do `catch` da partida e substituía a causa
original justamente na única linha que o operador leria.

## 7. Check mínimo antes do release

Antes de publicar um artefato:
- validar que o executável foi gerado com a versão correta;
- **`Praxis.exe --integrity-check` devolver `0`**;
- **abrir o executável uma vez e confirmar que a janela "Praxis" aparece e a interface renderiza.**
  Este item não é redundante com o anterior: o `--integrity-check` não lê a interface embutida, e
  um artefato com o Base64 descartado pelo compilador passa na checagem e falha só ao renderizar.
  Foi exatamente o que aconteceu antes da correção do artefato multi-linha;
- validar que a pasta não contém artefatos temporários;
- validar que o zip final não inclui `build/` local ou logs de desenvolvimento;
- confirmar que os documentos legais e de privacidade estão atualizados.

O executável precisa estar **fechado** antes de um novo build: o build limpa `stage/` e
`distribution/` no início, e um `Praxis.exe` aberto trava a limpeza com `UnauthorizedAccess`. Feche
o processo antes de recompilar.
