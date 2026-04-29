function createTemplate(filepath, varargin)
% createTemplate Create a standardized Excel template for reliability data entry
%
%   createTemplate(filepath)
%   createTemplate(filepath, 'IncludeStress', true, 'NumRows', 100)
%
% Inputs:
%   filepath - Output file path (.xlsx)
%
% Name-Value Parameters:
%   IncludeStress - (logical) Include a StressLevel column (default: false)
%   NumRows       - (double) Number of blank data rows to include (default: 100)
%
% The template contains:
%   - A 'Data' sheet with properly named columns and example rows
%   - An 'Instructions' sheet explaining the column format
%
% Example:
%   reliability.io.createTemplate('my_template.xlsx');
%   reliability.io.createTemplate('alt_template.xlsx', 'IncludeStress', true);

    p = inputParser;
    addRequired(p, 'filepath');
    addParameter(p, 'IncludeStress', false, @islogical);
    addParameter(p, 'NumRows', 100, @(x) isnumeric(x) && isscalar(x) && x > 0);
    parse(p, filepath, varargin{:});

    filepath = string(p.Results.filepath);
    includeStress = p.Results.IncludeStress;
    numRows = p.Results.NumRows;

    [~, ~, ext] = fileparts(filepath);
    if ~strcmpi(ext, '.xlsx')
        error('reliability:io:createTemplate:UnsupportedFormat', ...
            'Template format must be .xlsx. Got ''%s''.', ext);
    end

    if includeStress
        exampleTime = [500; 1200; 750; NaN(numRows, 1)];
        exampleCensored = [0; 0; 1; NaN(numRows, 1)];
        exampleStress = [85; 85; 105; NaN(numRows, 1)];

        dataTbl = table(exampleTime, exampleCensored, exampleStress, ...
            'VariableNames', {'Time', 'Censored', 'StressLevel'});
    else
        exampleTime = [500; 1200; 750; NaN(numRows, 1)];
        exampleCensored = [0; 0; 1; NaN(numRows, 1)];

        dataTbl = table(exampleTime, exampleCensored, ...
            'VariableNames', {'Time', 'Censored'});
    end

    writetable(dataTbl, filepath, 'Sheet', 'Data');

    if includeStress
        instructions = { ...
            'Column',       'Description'; ...
            'Time',         'Time-to-event or time-to-censoring (must be positive)'; ...
            'Censored',     '0 = failure observed, 1 = right-censored (still running)'; ...
            'StressLevel',  'Applied stress level (e.g., temperature, voltage)'; ...
            '', ''; ...
            'Notes:', ''; ...
            '- Delete the 3 example rows before entering your data', ''; ...
            '- All Time values must be > 0', ''; ...
            '- Use consistent units for Time and StressLevel', '' ...
        };
    else
        instructions = { ...
            'Column',       'Description'; ...
            'Time',         'Time-to-event or time-to-censoring (must be positive)'; ...
            'Censored',     '0 = failure observed, 1 = right-censored (still running)'; ...
            '', ''; ...
            'Notes:', ''; ...
            '- Delete the 3 example rows before entering your data', ''; ...
            '- All Time values must be > 0', '' ...
        };
    end

    instrTbl = cell2table(instructions(2:end, :), 'VariableNames', instructions(1, :));
    writetable(instrTbl, filepath, 'Sheet', 'Instructions');
end
