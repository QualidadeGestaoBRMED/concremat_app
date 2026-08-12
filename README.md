# Portal de Aprovação Documental

Aplicação web (R/Shiny) que permite ao cliente consultar, aprovar ou reprovar
documentos de conformidade (PGR, PCMSO) diretamente a partir de cards do
Pipefy, incluindo envio de anexos.

## Stack

- **[R](https://www.r-project.org/) + [Shiny](https://shiny.posit.co/)** — linguagem e framework web da aplicação
- **[bslib](https://rstudio.github.io/bslib/)** — tema/estilos base do Shiny
- **[shinyWidgets](https://dreamrs.github.io/shinyWidgets/)** — componentes de UI (select moderno, alertas)
- **[reactable](https://glin.github.io/reactable/)** — tabela de dados interativa
- **[shinymanager](https://datastorm-open.github.io/shinymanager/)** — autenticação (tela de login)
- **[scrypt](https://cran.r-project.org/package=scrypt)** — hash de senha (dependência do shinymanager)
- **[ghql](https://docs.ropensci.org/ghql/)** — cliente GraphQL, usado para consultar/atualizar a API do Pipefy
- **[tidyverse](https://www.tidyverse.org/)** — manipulação de dados (dplyr, purrr, etc.)
- **Docker** — empacotamento para deploy (`rocker/shiny` como imagem base)

## Como o app funciona, por cima

1. Ao logar, o app busca (via GraphQL) os cards nas fases "Aguardando Aprovação
   (PGR)" e "Aguardando Aprovação (PCMSO)" no Pipefy.
2. A pessoa escolhe um card, o app busca os campos/documentos desse card e do
   card "pai" relacionado, e monta uma tabela com essas informações.
3. Ao aprovar/reprovar, o app atualiza os campos do card no Pipefy
   (`updateCardField`) e, se houver anexo, faz upload direto para o storage
   do Pipefy (via uma URL pré-assinada que o próprio Pipefy gera) — nenhum
   arquivo fica armazenado neste servidor.

Toda a lógica de comunicação com o Pipefy está em `R/pipefy_connector.R`,
`R/file_processing.R` e `config/queries.R` (as queries/mutations GraphQL).

## Segurança

O app **não tinha nenhuma autenticação** originalmente: qualquer pessoa com a
URL conseguia ver e alterar dados de aprovação sem se identificar (o servidor
usava um token de escrita do Pipefy para qualquer visitante, sem checar quem
era). Isso foi corrigido com duas camadas:

- **Login obrigatório** ([R/auth.R](R/auth.R), [R/login_theme.R](R/login_theme.R)) — via `{shinymanager}`.
  Nada carrega (nem dados, nem a UI principal) antes de uma sessão autenticada
  no servidor. As credenciais nunca ficam no código-fonte, só em variáveis de
  ambiente (ver seção [Variáveis de ambiente](#variáveis-de-ambiente)), e a
  senha é guardada como hash (`scrypt`), nunca em texto puro.

- **Rate limiting de login** ([R/auth.R](R/auth.R)) — 5 tentativas erradas em
  5 minutos bloqueiam aquele IP por 15 minutos. Implementado nativamente em R
  (um `environment` em memória, sem banco de dados nem serviço externo),
  suficiente para o cenário atual de uma única instância do app. Se o app um
  dia escalar para múltiplas instâncias atrás de um load balancer, esse
  contador deixaria de ser compartilhado entre elas — nesse caso seria
  necessário centralizar em algo como Redis.

### Gerando o hash da senha

A senha do login nunca é guardada em texto puro — só o hash dela. Para gerar
(ou trocar) o hash, rode uma vez no R:

```r
scrypt::hashPassword("a-senha-que-voce-quer")
```

Copie o resultado (uma string longa) para a variável `APP_PASSWORD_HASH` — no
`.Renviron` local, ou nas variáveis de ambiente do serviço em produção. A
senha em texto puro pode ser descartada depois disso: só o hash é necessário
para o login funcionar, e não existe operação inversa (hash → senha).

## Variáveis de ambiente

O app depende de 4 variáveis, lidas de `config/.Renviron` localmente (nunca
commitado — está no `.gitignore`) ou das variáveis de ambiente do serviço em
produção. Veja [config/.Renviron.example](config/.Renviron.example) para o
formato exato e como gerar cada valor:

| Variável | O que é |
|---|---|
| `token` | Token de acesso à API do Pipefy (com prefixo `Bearer `) |
| `PIPEFY_URL` | Endpoint GraphQL do Pipefy (fixo: `https://api.pipefy.com/graphql`) |
| `APP_USER` | Usuário da tela de login |
| `APP_PASSWORD_HASH` | Hash (`scrypt`) da senha da tela de login |

## Como rodar localmente

Pré-requisitos: [R](https://cran.r-project.org/) instalado (o app foi
desenvolvido/testado com R 4.6, mas qualquer R 4.x recente deve funcionar).

```r
# 1. Instale os pacotes (uma vez só)
install.packages(c(
  "shiny", "bslib", "DT", "tidyverse", "ghql", "jsonlite",
  "reactable", "shinyWidgets", "shinymanager"
))
```

```powershell
# 2. Configure as credenciais
copy config\.Renviron.example config\.Renviron
# edite config\.Renviron com os valores reais (veja a seção acima)

# 3. Rode o app
Rscript -e "shiny::runApp('.', launch.browser=TRUE)"
```

## Deploy

O projeto está preparado para deploy via Docker no [Render](https://render.com)
(`Dockerfile` + `render.yaml` na raiz — builda a imagem automaticamente a cada
push, sem precisar buildar/subir nada manualmente). As 4 variáveis de
ambiente listadas acima precisam ser cadastradas no painel do serviço no
Render (Environment), no mesmo formato do `.Renviron.example`.

> Se o app estiver hospedado em outro lugar (ex: Posit Connect) além ou em
> vez do Render, vale atualizar esta seção com o processo de deploy correto
> — o `Dockerfile`/`render.yaml` documentam apenas o caminho via Render.

## Estrutura do projeto

```
app.R                   # ponto de entrada: monta a UI segura + server
global.R                # carrega todos os outros arquivos R/ e as libs
R/
  ui.R                  # interface da página principal (pós-login)
  server.R              # lógica reativa da página principal
  auth.R                # credenciais, login e rate limiting
  login_theme.R          # tema/HTML customizado da tela de login
  pipefy_connector.R    # chamadas à API GraphQL do Pipefy
  file_processing.R     # upload de anexos (presigned URL do Pipefy)
  data_processing.R     # transformação dos dados vindos do Pipefy
  validations.R         # validações do card buscado
  helpers.R             # funções utilitárias diversas
config/
  api_config.R          # inicializa a conexão GraphQL com o Pipefy
  queries.R             # queries/mutations GraphQL usadas no app
  .Renviron.example     # modelo das variáveis de ambiente necessárias
  .Renviron              # (não versionado) credenciais reais, local
www/
  fonts/, img/          # assets da identidade visual (fontes, logos)
```
