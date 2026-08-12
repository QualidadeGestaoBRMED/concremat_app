library(shinymanager)

# Usuário e senha (já em hash) vêm de variáveis de ambiente (config/.Renviron
# localmente, ou variáveis de ambiente do Render em produção). Nunca ficam
# escritos em texto puro no código-fonte.
#
# Para gerar uma nova senha, rode uma vez:
#   scrypt::hashPassword("sua_senha_aqui")
# e cole o resultado em APP_PASSWORD_HASH no .Renviron.
#
# Importante: as credenciais são montadas em tempo de execução (não no
# carregamento do arquivo). O Shiny carrega os arquivos de R/ automaticamente
# antes de rodar app.R, o que pode acontecer antes do config/.Renviron ser
# lido — então lemos as variáveis de ambiente sob demanda, dentro da função,
# em vez de uma vez só no topo do script.

get_credentials <- function() {
  readRenviron("config/.Renviron")

  data.frame(
    user = Sys.getenv("APP_USER"),
    password = Sys.getenv("APP_PASSWORD_HASH"),
    is_hashed_password = TRUE,
    stringsAsFactors = FALSE
  )
}
