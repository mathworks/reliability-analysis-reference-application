function data = import_csv(filepath, options)
%IMPORT_CSV Compatibility shim: forwards to importData.
%   data = import_csv(filepath)
%   data = import_csv(filepath, options)
%
%   Accepts old-style options struct with snake_case fields and converts
%   them to Name-Value pairs for reliability.io.importData.
%
%   Supported options struct fields:
%     time_col    -> 'TimeColumn'
%     censor_col  -> 'CensorColumn'
%     stress_col  -> 'StressColumn'
%     censor_val  -> 'CensorValue'
%     label       -> 'Label'
%     units       -> 'Units'
%     stress_type -> 'StressType'

    args = {};
    if nargin >= 2 && isstruct(options)
        args = convertOptions(options);
    end

    data = reliability.io.importData(filepath, args{:});
end

function nvPairs = convertOptions(opts)
    map = { ...
        'time_col',    'TimeColumn'; ...
        'censor_col',  'CensorColumn'; ...
        'stress_col',  'StressColumn'; ...
        'censor_val',  'CensorValue'; ...
        'label',       'Label'; ...
        'units',       'Units'; ...
        'stress_type', 'StressType' ...
    };

    nvPairs = {};
    for k = 1:size(map, 1)
        if isfield(opts, map{k, 1})
            nvPairs{end+1} = map{k, 2}; %#ok<AGROW>
            nvPairs{end+1} = opts.(map{k, 1}); %#ok<AGROW>
        end
    end
end
