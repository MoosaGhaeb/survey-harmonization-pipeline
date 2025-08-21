# R/run_pipeline.R

source("R/functions.R")

anes_file_path <- "data/raw/anes_2020.dta"
ces_file_path  <- "data/raw/ces_2021.dta"

db_credentials <- list(
  drv = RPostgres::Postgres(),
  dbname = "survey_harmonization",
  host = "localhost",
  port = 5432,
  user = "postgres",
  password = Sys.getenv("DB_PASSWORD")
)

db_table_name <- "harmonized_survey_data"




print("--- Starting data harmonization pipeline ---")

print("Step 1: Loading and harmonizing raw data...")
final_data <- load_and_harmonize_data(anes_path = anes_file_path,
                                      ces_path = ces_file_path)
print("Data processing complete.")

print("Step 2: Loading processed data into database...")
load_data_to_db(data_to_load = final_data,
                table_name = db_table_name,
                db_creds = db_credentials)

print("--- Pipeline finished successfully! ---")
