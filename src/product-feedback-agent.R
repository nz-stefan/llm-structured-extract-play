#################################################################################
# Load online mentions of a product of interest and assign categories to each 
# mention along with its sentiment using an LLM.
#
# Author: Stefan Schliebs
# Created: Sun Aug 24 23:37:59 2025
#################################################################################


library(httr2)
library(dplyr)
library(purrr)
library(ellmer)
library(duckdb)


# Configuration -----------------------------------------------------------

# product to report on
PRODUCT_NAME <- "iPhone 16 Pro"

# Reddit URL to product of interest
URL_PRODUCT_MENTIONS <- "https://www.reddit.com/r/iPhone16Pro/hot.json?limit=100&after=t3_1mdz1al"

# name of the quarto report template to render
F_QUARTO_REPORT <- "src/report.qmd"

# path to the DuckDB database file
F_DUCKDB <- "/home/rstudio/mentions.duckdb"

# system prompt to use for LLM invocation
F_PROMPT <- "src/prompt.md"


# Step 1: Load mentions from Reddit ---------------------------------------

json_repsonse <- request(URL_PRODUCT_MENTIONS) %>% 
  req_perform() %>% 
  resp_body_json()

d_mentions <- json_repsonse$data$children %>% 
  map(function(x) {
    tibble(
      id = x$data$id,
      created = as.POSIXct(x$data$created),
      title = x$data$title,
      text = x$data$selftext
    )
  }) %>% 
  list_rbind() %>% 
  slice(-1) %>% 
  filter(text != "")


# Step 2: Assign category and sentiment -----------------------------------

system_prompt <- readLines(F_PROMPT)

# define the JSON response schema for ellmer to automatically convert response to dataframe
type_response <- type_object(
  topic = type_string(description = "Topic category of the user review"),
  sentiment = type_string(description = "Sentiment of the user review")
)

d_mentions_subset <- d_mentions # %>% head(10)

text_list <- d_mentions_subset %>% 
  mutate(prompt = paste(title, "\n", text)) %>% 
  pull(prompt) %>% 
  as.list()

chat <- chat_openai(system_prompt = system_prompt)

d_mentions_processed <- parallel_chat_structured(
    chat,
    prompts = text_list, 
    type = type_response,
    # max_active = 4
  ) %>% 
  bind_cols(d_mentions_subset) %>% 
  select(id, created, title, text, topic, sentiment)


# Step 3: Store to DB -----------------------------------------------------

# connect to database
con <- dbConnect(duckdb(), F_DUCKDB)

# write new records into DB
if (! dbExistsTable(con, "mentions")) {
  # table does not exist yet -> just store all mentions 
  dbWriteTable(con, "mentions", d_mentions_processed)
} else {
  # table already exists -> store the new mentions only
  
  # get IDs of existing mentions
  d_existing_ids <- dbGetQuery(con, "select distinct id from mentions")
  
  # only keep non-existing mentions
  d_new_records <- d_mentions_processed %>% 
    anti_join(d_existing_ids, by = "id")
  
  # append new mentions to table
  dbWriteTable(con, "mentions", d_new_records, append = TRUE)
}

# disconnect DB connection
dbDisconnect(con)


# Step 4: Create report ---------------------------------------------------

# determine file name
f_output_report <- paste0(snakecase::to_any_case(PRODUCT_NAME, case = "snake", sep_out = "-"), ".html")

# render report
quarto::quarto_render(
  input = F_QUARTO_REPORT, 
  output_file = f_output_report,
  execute = TRUE,
  execute_params = list(
    created_date = Sys.Date(),
    product_name = PRODUCT_NAME,
    mentions_src = URL_PRODUCT_MENTIONS,
    f_duckdb = F_DUCKDB
  )
)
