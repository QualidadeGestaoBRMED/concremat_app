library(shiny)

source("global.R")
source("R/ui.R")
source("R/server.R")

ui_secured <- secure_app(
  ui,
  tags_top = login_tags_top,
  head_auth = login_head_auth,
  language = "pt-BR"
)

server_secured <- function(input, output, session) {
  res_auth <- secure_server(check_credentials = check_credentials(get_credentials()))
  server(input, output, session)
}

shinyApp(ui = ui_secured, server = server_secured)
