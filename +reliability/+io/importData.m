function data = importData(filepath, varargin)
% importData Import reliability data from an Excel or CSV file
%
%   data = importData(filepath)
%   data = importData(filepath, 'TimeColumn', 'Hours', 'CensorColumn', 'Status', ...)
%
% Inputs:
%   filepath - Path to an Excel (.xlsx, .xls) or CSV (.csv) file
%
% Name-Value Parameters:
%   TimeColumn   - (string) Name of the time column (default: 'Time')
%   CensorColumn - (string) Name of the censor indicator column (default: 'Censored')
%   StressColumn - (string) Name of the stress column (default: '' = none)
%   CensorValue  - Value that indicates censored (default: 1)
%   Sheet        - (string|double) Excel sheet name or number (default: 1)
%   Label        - (string) Dataset label (default: filename)
%   Units        - (string) Time units (default: 'hours')
%   StressType   - (string) Stress type description (default: '')
%
% Output:
%   data - reliability.utils.ReliabilityData object
%
% Example:
%   data = reliability.io.importData('bearing_data.csv');
%   data = reliability.io.importData('alt_test.xlsx', ...
%       'TimeColumn', 'Hours', 'StressColumn', 'Temp_C', ...
%       'StressType', 'Temperature_C');

    p = inputParser;
    addRequired(p, 'filepath');
    addParameter(p, 'TimeColumn', 'Time');
    addParameter(p, 'CensorColumn', 'Censored');
    addParameter(p, 'StressColumn', '');
    addParameter(p, 'CensorValue', 1);
    addParameter(p, 'Sheet', 1);
    addParameter(p, 'Label', '');
    addParameter(p, 'Units', 'hours');
    addParameter(p, 'StressType', '');
    parse(p, filepath, varargin{:});

    filepath = string(p.Results.filepath);
    rawTimeCol = p.Results.TimeColumn;
    rawCensorCol = p.Results.CensorColumn;
    rawStressCol = p.Results.StressColumn;
    censorValue = p.Results.CensorValue;
    sheet = p.Results.Sheet;
    labelStr = string(p.Results.Label);
    unitsStr = string(p.Results.Units);
    stressTypeStr = string(p.Results.StressType);

    if ~isfile(filepath)
        error('reliability:io:importData:FileNotFound', ...
            'File not found: %s', filepath);
    end

    [~, fname, ext] = fileparts(filepath);
    ext = lower(ext);

    switch ext
        case {'.xlsx', '.xls'}
            tbl = readtable(filepath, 'Sheet', sheet);
        case '.csv'
            tbl = readtable(filepath);
        otherwise
            error('reliability:io:importData:UnsupportedFormat', ...
                'Unsupported file format ''%s''. Use .xlsx, .xls, or .csv.', ext);
    end

    colNames = tbl.Properties.VariableNames;

    % Resolve column identifiers (numeric index, categorical, or string)
    timeCol = resolveColumn(rawTimeCol, colNames, 'TimeColumn');
    censorCol = resolveColumn(rawCensorCol, colNames, 'CensorColumn');
    stressCol = resolveColumn(rawStressCol, colNames, 'StressColumn');

    if ~ismember(timeCol, colNames)
        error('reliability:io:importData:ColumnNotFound', ...
            'Time column ''%s'' not found. Available columns: %s', ...
            timeCol, strjoin(string(colNames), ', '));
    end
    if ~ismember(censorCol, colNames)
        error('reliability:io:importData:ColumnNotFound', ...
            'Censor column ''%s'' not found. Available columns: %s', ...
            censorCol, strjoin(string(colNames), ', '));
    end

    timeValues = tbl.(timeCol);
    censorRaw = tbl.(censorCol);

    if islogical(censorRaw)
        censoredLogical = censorRaw;
    elseif isnumeric(censorRaw)
        censoredLogical = censorRaw == censorValue;
    elseif iscellstr(censorRaw) || isstring(censorRaw)
        censoredLogical = strcmpi(string(censorRaw), string(censorValue));
    else
        error('reliability:io:importData:InvalidCensorType', ...
            'Censor column must be logical, numeric, or string.');
    end

    args = {};

    if stressCol ~= ""
        if ~ismember(stressCol, colNames)
            error('reliability:io:importData:ColumnNotFound', ...
                'Stress column ''%s'' not found. Available columns: %s', ...
                stressCol, strjoin(string(colNames), ', '));
        end
        args = [args, {'StressLevel', tbl.(stressCol)}];
    end

    if labelStr == ""
        labelStr = string(fname);
    end
    args = [args, {'Label', labelStr, 'Units', unitsStr}];

    if stressTypeStr ~= ""
        args = [args, {'StressType', stressTypeStr}];
    end

    data = reliability.utils.ReliabilityData(timeValues, censoredLogical, args{:});
end

function s = resolveColumn(val, colNames, paramName)
% Resolve a column identifier to a column name string.
% Accepts: char, string, categorical, or numeric index.
    if isnumeric(val) && ~isempty(val)
        idx = round(val);
        if idx >= 1 && idx <= numel(colNames)
            s = string(colNames{idx});
        else
            error('reliability:io:importData:InvalidColumnIndex', ...
                '%s index %d is out of range (table has %d columns).', ...
                paramName, idx, numel(colNames));
        end
    else
        s = string(val);
    end
end
