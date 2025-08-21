#' Load, Harmonize, and Combine Survey Data
#'
#' This function reads the raw ANES and CES data, applies harmonization rules
#' for education and ideology, and combines them into a single data frame.
#'
#' @param anes_path File path to the ANES .dta file.
#' @param ces_path File path to the CES .dta file.
#' @return A single, combined tibble with harmonized data.
load_and_harmonize_data <- function(anes_path, ces_path) {
  
  library(haven)
  library(dplyr)
  
  anes_raw <- read_dta(anes_path)
  ces_raw  <- read_dta(ces_path)
  
  anes_clean <- anes_raw %>%
    transmute(
      respondent_id = paste0("USA_", V200001),
      country       = "USA",
      education     = case_when(
        V201510 == 1      ~ 1L, # No HS
        V201510 == 2      ~ 2L, # HS Grad
        V201510 %in% 3:5  ~ 3L, # Some College / Associate
        V201510 == 6      ~ 4L, # Bachelor's Degree
        V201510 %in% 7:8  ~ 5L, # Post-grad
        TRUE              ~ NA_integer_
      ),
      ideology = case_when(
        V201200 == 1      ~ 1L, # Left/Liberal
        V201200 %in% 2:3  ~ 2L, # Center-Left
        V201200 == 4      ~ 3L, # Center
        V201200 %in% 5:6  ~ 4L, # Center-Right
        V201200 == 7      ~ 5L, # Right/Conservative
        TRUE              ~ NA_integer_
      )
    )
  
  ces_clean <- ces_raw %>%
    transmute(
      respondent_id = paste0("CAN_", cps21_ResponseId),
      country       = "CAN",
      education     = case_when(
        cps21_education %in% 1:4      ~ 1L, # No HS
        cps21_education == 5          ~ 2L, # HS Grad
        cps21_education %in% 6:8      ~ 3L, # Some College / Post-secondary
        cps21_education == 9          ~ 4L, # Bachelor's Degree
        cps21_education %in% 10:11    ~ 5L, # Post-grad
        TRUE                          ~ NA_integer_
      ),
      ideology = case_when(
        cps21_lr_scale_bef_1 %in% 0:2 ~ 1L, # Left
        cps21_lr_scale_bef_1 %in% 3:4 ~ 2L, # Center-Left
        cps21_lr_scale_bef_1 == 5     ~ 3L, # Center
        cps21_lr_scale_bef_1 %in% 6:7 ~ 4L, # Center-Right
        cps21_lr_scale_bef_1 %in% 8:10 ~ 5L, # Right
        TRUE                          ~ NA_integer_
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
#' @param data_to_load The R data frame to be loaded into the database.
#' @param table_name A character string specifying the name of the target database table.
#' @param db_creds A list containing the database connection credentials.
#' @return Invisible NULL. The function is called for its side effect of writing to a database.
load_data_to_db <- function(data_to_load, table_name, db_creds) {
  
  library(DBI)
  library(RPostgres)
  
  con <- NULL
  tryCatch({
    con <- do.call(dbConnect, db_creds)
    
    truncate_command <- paste0("TRUNCATE TABLE ", dbQuoteIdentifier(con, table_name), ";")
    
    dbExecute(con, truncate_command)
    
    dbWriteTable(con, table_name, data_to_load,
                 append = TRUE, row.names = FALSE)
    
  }, error = function(e) {
    print(paste("An error occurred:", e$message))
  }, finally = {
    if (!is.null(con) && dbIsValid(con)) {
      dbDisconnect(con)
    }
  })
}