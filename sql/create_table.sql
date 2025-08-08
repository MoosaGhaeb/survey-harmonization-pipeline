-- Drop the table if it already exists to ensure a clean start
DROP TABLE IF EXISTS harmonized_survey_data;

-- Create the table to hold our harmonized data
CREATE TABLE harmonized_survey_data (
    respondent_id VARCHAR(255) PRIMARY KEY, -- Unique identifier for each respondent
    country VARCHAR(50), -- Country of the survey (USA or CAN)
    education INTEGER,   -- Our 5-point harmonized education scale
    ideology INTEGER     -- Our 5-point harmonized ideology scale
);

-- Optional: Add comments to the columns for documentation within the database
COMMENT ON COLUMN harmonized_survey_data.education IS '1:No HS, 2:HS Grad, 3:Some College, 4:College Degree, 5:Post-grad';
COMMENT ON COLUMN harmonized_survey_data.ideology IS '1:Left/Liberal, 2:Center-Left, 3:Center, 4:Center-Right, 5:Right/Conservative';