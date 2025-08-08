# R/functions.R

#' Load, Harmonize, and Combine Survey Data
#'
#' This function reads the raw ANES and CES data, applies harmonization rules
#' for education and ideology, and combines them into a single data frame.
#'
#' @param anes_path
#' @param ces_path
#' @return

load_and_harmonize_data <- function(anes_path, ces_path) {
  
  library(haven)
  library(dplyr)
  
  anes_raw <- read_dta(anes_path)
  ces_raw  <- read_dta(ces_path)
  
  anes_clean <- anes_raw %>%
    transmute(
      respondent_id = paste0("USA_", V200001),
      country = "USA",
      education = case_when(
        V201510 == 1 ~ 1, V201510 == 2 ~ 2, V201510 %in% c(3, 4) ~ 3,
        V201510 == 5 ~ 4, V201510 %in% c(6, 7) ~ 5, TRUE ~ NA_integer_
      ),
      ideology = case_when(
        V201200 %in% c(1, 2) ~ 1, V201200 == 3 ~ 2, V201200 == 4 ~ 3,
        V201200 == 5 ~ 4, V201200 %in% c(6, 7) ~ 5, TRUE ~ NA_integer_
      )
    )
  
  ces_clean <- ces_raw %>%
    transmute(
      respondent_id = paste0("CAN_", cps21_ResponseId),
      country = "CAN",
      education = case_when(
        cps21_education %in% 1:5 ~ 1, cps21_education == 6 ~ 2,
        cps21_education %in% 7:9 ~ 3, cps21_education == 10 ~ 4,
        cps21_education == 11 ~ 5, TRUE ~ NA_integer_
      ),
      ideology = case_when(
        cps21_lr_scale_bef_1 %in% 0:2 ~ 1, cps21_lr_scale_bef_1 %in% 3:4 ~ 2,
        cps21_lr_scale_bef_1 == 5 ~ 3, cps21_lr_scale_bef_1 %in% 6:7 ~ 4,
        cps21_lr_scale_bef_1 %in% 8:10 ~ 5, TRUE ~ NA_integer_
      )
    )
  
  combined_data <- bind_rows(anes_clean, ces_clean)
  
  return(combined_data)
}



#' Load Data Frame to a PostgreSQL Table
#'
#' This function connects to a PostgreSQL database, truncates (wipes) a
#' specified table, and then loads the contents of an R data frame into it.
#'
#' @param data_to_load
#' @param table_name
#' @param db_creds
#' @return

load_data_to_db <- function(data_to_load, table_name, db_creds) {
  
  library(DBI)
  library(RPostgres)
  
  con <- NULL
  tryCatch({
    con <- do.call(dbConnect, db_creds)
    print("Successfully connected to PostgreSQL!")
    
    truncate_command <- paste0("TRUNCATE TABLE ", dbQuoteIdentifier(con, table_name), ";")
    
    dbExecute(con, truncate_command)
    print(paste("Table '", table_name, "' truncated.", sep = ""))
    
    dbWriteTable(con, table_name, data_to_load,
                 append = TRUE, row.names = FALSE)
    print("Data successfully written to the database!")
    
  }, error = function(e) {
    print(paste("An error occurred:", e$message))
  }, finally = {
    if (!is.null(con) && dbIsValid(con)) {
      dbDisconnect(con)
      print("Database connection closed.")
    }
  })
}