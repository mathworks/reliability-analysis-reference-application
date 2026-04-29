function exportData(data, filepath, varargin)
% exportData Export ReliabilityData to an Excel or CSV file
%
%   exportData(data, filepath)
%   exportData(data, filepath, 'Precision', 16)
%
% Inputs:
%   data     - reliability.utils.ReliabilityData object (scalar or array)
%   filepath - Output file path (.xlsx, .xls, or .csv)
%
% Name-Value Parameters:
%   Precision - Number of significant digits (default: 16)
%   Sheet     - Excel sheet name (default: 'ReliabilityData')
%
% Example:
%   data = reliability.utils.ReliabilityData([100;200;300], [false;true;false]);
%   reliability.io.exportData(data, 'output.csv');

    p = inputParser;
    addRequired(p, 'data');
    addRequired(p, 'filepath');
    addParameter(p, 'Precision', 16, @(x) isnumeric(x) && isscalar(x) && x > 0);
    addParameter(p, 'Sheet', 'ReliabilityData');
    parse(p, data, filepath, varargin{:});

    filepath = string(p.Results.filepath);
    precision = p.Results.Precision;
    sheetName = string(p.Results.Sheet);

    [~, ~, ext] = fileparts(filepath);
    ext = lower(ext);

    if isscalar(data)
        tbl = data.toTable();
    else
        tblParts = cell(numel(data), 1);
        for k = 1:numel(data)
            tblParts{k} = data(k).toTable();
        end
        tbl = vertcat(tblParts{:});
    end

    fmt = sprintf('%%.%dg', precision);
    numCols = tbl.Properties.VariableNames;
    for c = 1:numel(numCols)
        col = tbl.(numCols{c});
        if isnumeric(col)
            tbl.(numCols{c}) = round(col, precision, 'significant');
        end
    end

    switch ext
        case '.csv'
            fid = fopen(filepath, 'w');
            if fid == -1
                error('reliability:io:exportData:FileOpenError', ...
                    'Cannot open file for writing: %s', filepath);
            end
            cleanupObj = onCleanup(@() fclose(fid));

            header = strjoin(string(tbl.Properties.VariableNames), ',');
            fprintf(fid, '%s\n', header);

            nCols = width(tbl);
            for row = 1:height(tbl)
                parts = strings(1, nCols);
                for col = 1:nCols
                    val = tbl{row, col};
                    if islogical(val)
                        parts(col) = string(double(val));
                    elseif isnumeric(val)
                        parts(col) = string(sprintf(fmt, val));
                    else
                        parts(col) = string(val);
                    end
                end
                fprintf(fid, '%s\n', join(parts, ','));
            end

        case {'.xlsx', '.xls'}
            writetable(tbl, filepath, 'Sheet', sheetName);

        otherwise
            error('reliability:io:exportData:UnsupportedFormat', ...
                'Unsupported file format ''%s''. Use .xlsx, .xls, or .csv.', ext);
    end
end
