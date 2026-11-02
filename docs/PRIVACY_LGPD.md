# Política de privacidade e LGPD

## 1. Objetivo

Este documento define a política de uso, retenção e minimização de dados para o Praxis. O objetivo do projeto é operar com o mínimo necessário para executar a automação no ambiente corporativo, sem expor dados pessoais ou operacionais além do estritamente necessário.

## 2. Dados tratados

O Praxis pode processar, em memória e em arquivos locais, apenas informações estritamente necessárias para realizar a automação e registrar a execução.

Em geral, isso inclui:
- identificadores de telas e módulos do MV;
- números de protocolo, remessa, conta e documento quando exigidos pela operação;
- mensagens de status e erros de execução;
- metadados do ambiente operacional, como caminho de execução e versão do aplicativo.

## 3. Regras de minimização

- não versionar logs de produção;
- não publicar logs, screenshots ou dados de operação em repositórios públicos;
- não incluir números sensíveis em mensagens de texto se houver alternativa adequada;
- registrar somente o conteúdo necessário para diagnóstico técnico;
- evitar armazenamento de dados pessoais além do escopo funcional.

## 4. Logs do sistema

O Praxis deve gravar logs de execução em diretório local controlado, como `Documentos\Praxis\Logs`, com conteúdo técnico e reduzido.

Regra principal:
- o arquivo de log deve conter apenas o que é necessário para investigar falha ou auditoria técnica;
- evitar gravar dados completos de clientes, contas ou documentos quando o processo puder ser diagnosticado sem a informação sensível.
- valores recusados incluídos em mensagens de erro são limitados pelo valor de `limites.unidades_utf16_valor_recusado` em `lib/base/configuracao.json` e marcados com `[truncado]`; esse limite reduz volume, mas não anonimiza nem redige dado sensível.

### 4.1 Logs que o Praxis grava

O Praxis grava três tipos de arquivo nessa pasta, com finalidades distintas:

| Arquivo | Quando é criado | O que contém |
|---|---|---|
| `<id-do-macro>_<data-hora>[_NN].txt` dentro de `Logs/<id-do-macro>/` | No início de cada execução de macro, quando o macro é aceito. | Cada execução cria um arquivo próprio com timestamp no nome; arquivos anteriores não são alterados. São mantidos os cinco logs mais recentes por macro. O conteúdo inclui versão, cabeçalho com id e data/hora, e uma linha por mensagem nos níveis `detalhe`, `etapa`, `aviso` e `erro`. Esses arquivos podem conter números de conta, protocolo ou remessa. |
| `<id-do-macro>_<data-hora>_<motivo>[_NN].png` dentro de `Logs/<id-do-macro>/imagens/` | Só quando o MV mostra um popup que o Praxis não reconhece: popup de erro do envio de documentos sem setor nem protocolo legível, ou popup de recusa do FFCV que não é uma das recusas conhecidas. O print é gravado antes de o popup ser fechado. | Imagem PNG da janela do popup, com a barra de título. **Pode conter número de conta, protocolo ou remessa.** O nome leva o do log da execução, para ligar o print ao log que o explica. **Não há poda automática:** a pasta cresce até o operador apagá-la. Se o print não puder ser salvo, a execução segue com o erro original e um aviso no log. |
| `integridade.txt` | **Apenas** quando a verificação de integridade do pacote falha. Nunca é criado quando o Praxis está íntegro. | Hora (`HH:mm:ss`) e uma linha por arquivo com problema, no formato `<caminho relativo ao pacote> | <motivo>`, sendo o motivo `ausente`, `divergente` ou `ilegivel`. Quando divergente, traz os dois hashes SHA-256. |

O `integridade.txt` **não contém dados de operação**: nenhum número de conta, protocolo, remessa
ou XML, e nenhum caminho absoluto de máquina — o caminho gravado é sempre relativo ao pacote. Ele
existe para o setor identificar se o pacote chegou da rede com algum arquivo faltando, alterado ou
corrompido, e pode ser compartilhado para diagnóstico sem risco de dados pessoais.

O critério geral de minimização desta seção se aplica principalmente ao log por macro, que é o
único que pode conter dado de operação.

## 5. Compartilhamento e publicação

Não devem ser compartilhados:
- arquivos de log com dados reais de operação;
- imagens de telas com dados de cliente, conta, protocolo ou remessa;
- layouts de banco de dados ou estruturas internas do sistema alvo.

## 6. Retenção

A retenção de logs deve seguir a política do ambiente corporativo. Em regra:
- manter apenas o log atual do macro em execução;
- apagar a pasta `Logs/<id-do-macro>/imagens/` depois do diagnóstico: os prints de popup não têm poda automática;
- limpar arquivos temporários após uso;
- remover artefatos locais quando a operação não exigir mais a informação.

## 7. Responsabilidade do operador

O operador é responsável por:
- manter a máquina e a pasta de trabalho em ambiente controlado;
- não enviar logs sensíveis por e-mail ou chat coletivo;
- confirmar, antes de compartilhar qualquer diagnóstico, se os dados foram minimizados.

## 8. Compatibilidade com a operação

O Praxis pode registrar pequenos identificadores para rastrear a execução do fluxo e detectar falhas. Porém, qualquer dado que possa ser considerado sensible deve ser reduzido, mascarado ou omitido antes de qualquer compartilhamento externo.

## 9. Observação

Este documento é um baseline operacional e deve ser revisado junto com o processo de distribuição e publicação do aplicativo, especialmente quando houver integração com ambientes externos ou com o GitHub Releases.
