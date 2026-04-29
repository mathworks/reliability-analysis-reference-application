classdef ReliabilityData
    % ReliabilityData Core data container for time-to-event reliability data
    %
    % Properties:
    %   Time        - (Nx1 double) Time-to-event or time-to-censoring values
    %   Censored    - (Nx1 logical) true = right-censored, false = failure
    %   StressLevel - (Nx1 double) Optional stress level for ALT data
    %   Label       - (string) Dataset label/description
    %   Units       - (string) Time units (e.g., "hours", "cycles", "km")
    %   StressType  - (string) Stress type (e.g., "Temperature_C", "Current_mA")
    %   Source      - (string) Data source file path
    %
    % Example:
    %   t = [100; 200; 150; 300];
    %   c = [false; false; true; false];
    %   rd = reliability.utils.ReliabilityData(t, c, 'Label', "Motor bearings");
    %   rd.summary();

    properties
        Time (:,1) double
        Censored (:,1) logical
        StressLevel (:,1) double = []
        Label (1,1) string = ""
        Units (1,1) string = "hours"
        StressType (1,1) string = ""
        Source (1,1) string = ""
    end

    properties (Dependent)
        Censor             % Alias for Censored (used by .mlapp callbacks)
        NumObservations    % Alias for sampleSize
        NumFailures        % Alias for numFailures
        NumCensored        % Alias for numCensored
    end

    methods
        % --- Dependent property getters ---
        function v = get.Censor(obj)
            v = obj.Censored;
        end
        function set.Censor(obj, v)
            obj.Censored = v;
        end
        function v = get.NumObservations(obj)
            v = numel(obj.Time);
        end
        function v = get.NumFailures(obj)
            v = sum(~obj.Censored);
        end
        function v = get.NumCensored(obj)
            v = sum(obj.Censored);
        end

        function obj = ReliabilityData(time, censored, varargin)
            % ReliabilityData Construct a ReliabilityData object
            %
            %   obj = ReliabilityData(time, censored)
            %   obj = ReliabilityData(time, censored, 'Name', Value, ...)
            %
            % Name-Value Parameters:
            %   StressLevel - (Nx1 double) Stress levels
            %   Label       - (string) Dataset label
            %   Units       - (string) Time units
            %   StressType  - (string) Stress type description

            if nargin == 0
                return
            end

            p = inputParser;
            addRequired(p, 'time', @(x) isnumeric(x) && isvector(x));
            addRequired(p, 'censored', @(x) (islogical(x) || isnumeric(x)) && isvector(x));
            addParameter(p, 'StressLevel', [], @(x) isnumeric(x) && (isempty(x) || isvector(x)));
            addParameter(p, 'Label', "");
            addParameter(p, 'Units', "hours");
            addParameter(p, 'StressType', "");
            addParameter(p, 'Source', "");
            parse(p, time, censored, varargin{:});

            obj.Time = p.Results.time(:);
            obj.Censored = logical(p.Results.censored(:));
            obj.StressLevel = p.Results.StressLevel(:);
            obj.Label = string(p.Results.Label);
            obj.Units = string(p.Results.Units);
            obj.StressType = string(p.Results.StressType);
            obj.Source = string(p.Results.Source);

            obj.validate();
        end

        function n = sampleSize(obj)
            % sampleSize Total number of observations
            n = numel(obj.Time);
        end

        function nf = numFailures(obj)
            % numFailures Number of failure (uncensored) observations
            nf = sum(~obj.Censored);
        end

        function nc = numCensored(obj)
            % numCensored Number of right-censored observations
            nc = sum(obj.Censored);
        end

        function ft = failureTimes(obj)
            % failureTimes Extract failure times only
            ft = obj.Time(~obj.Censored);
        end

        function ct = censorTimes(obj)
            % censorTimes Extract censored times only
            ct = obj.Time(obj.Censored);
        end

        function subdata = filterByStress(obj, stressValue)
            % filterByStress Return a new ReliabilityData filtered by stress level
            %
            %   subdata = filterByStress(obj, stressValue)

            if isempty(obj.StressLevel)
                error('reliability:utils:ReliabilityData:NoStress', ...
                    'No StressLevel data available for filtering.');
            end

            mask = obj.StressLevel == stressValue;
            if ~any(mask)
                error('reliability:utils:ReliabilityData:StressNotFound', ...
                    'Stress level %.4g not found in data.', stressValue);
            end

            subdata = reliability.utils.ReliabilityData( ...
                obj.Time(mask), obj.Censored(mask), ...
                'StressLevel', obj.StressLevel(mask), ...
                'Label', obj.Label + " (stress=" + string(stressValue) + ")", ...
                'Units', obj.Units, ...
                'StressType', obj.StressType);
        end

        function levels = uniqueStressLevels(obj)
            % uniqueStressLevels Get sorted unique stress levels
            if isempty(obj.StressLevel)
                levels = [];
            else
                levels = unique(obj.StressLevel);
            end
        end

        function validate(obj)
            % validate Check internal consistency of the data
            %
            % Throws an error if:
            %   - Time contains non-positive values
            %   - Time and Censored have different lengths
            %   - StressLevel (if non-empty) has different length than Time

            if any(obj.Time <= 0)
                error('reliability:utils:ReliabilityData:NonPositiveTime', ...
                    'All Time values must be positive.');
            end

            if numel(obj.Time) ~= numel(obj.Censored)
                error('reliability:utils:ReliabilityData:LengthMismatch', ...
                    'Time (%d) and Censored (%d) must have the same length.', ...
                    numel(obj.Time), numel(obj.Censored));
            end

            if ~isempty(obj.StressLevel) && numel(obj.StressLevel) ~= numel(obj.Time)
                error('reliability:utils:ReliabilityData:StressLengthMismatch', ...
                    'StressLevel (%d) must have the same length as Time (%d).', ...
                    numel(obj.StressLevel), numel(obj.Time));
            end
        end

        function summary(obj)
            % summary Print summary statistics to the command window

            fprintf('\n=== ReliabilityData Summary ===\n');
            if obj.Label ~= ""
                fprintf('  Label:       %s\n', obj.Label);
            end
            fprintf('  Units:       %s\n', obj.Units);
            fprintf('  Sample size: %d\n', obj.sampleSize());
            fprintf('  Failures:    %d (%.1f%%)\n', obj.numFailures(), ...
                100 * obj.numFailures() / obj.sampleSize());
            fprintf('  Censored:    %d (%.1f%%)\n', obj.numCensored(), ...
                100 * obj.numCensored() / obj.sampleSize());
            fprintf('  Time range:  [%.4g, %.4g] %s\n', ...
                min(obj.Time), max(obj.Time), obj.Units);

            if ~isempty(obj.StressLevel)
                levels = obj.uniqueStressLevels();
                if obj.StressType ~= ""
                    fprintf('  Stress type: %s\n', obj.StressType);
                end
                fprintf('  Stress levels (%d): ', numel(levels));
                fprintf('%.4g ', levels);
                fprintf('\n');
            end
            fprintf('===============================\n\n');
        end

        function tbl = toTable(obj)
            % toTable Convert to a MATLAB table
            %
            %   tbl = toTable(obj)

            if isempty(obj.StressLevel)
                tbl = table(obj.Time, obj.Censored, ...
                    'VariableNames', {'Time', 'Censored'});
            else
                tbl = table(obj.Time, obj.Censored, obj.StressLevel, ...
                    'VariableNames', {'Time', 'Censored', 'StressLevel'});
            end
        end
    end

    methods (Static)
        function obj = fromTable(tbl)
            % fromTable Construct ReliabilityData from a MATLAB table
            %
            %   obj = reliability.utils.ReliabilityData.fromTable(tbl)
            %
            % The table must contain columns 'Time' and 'Censored'.
            % A 'StressLevel' column is optional.

            if ~istable(tbl)
                error('reliability:utils:ReliabilityData:NotATable', ...
                    'Input must be a MATLAB table.');
            end

            colNames = tbl.Properties.VariableNames;

            if ~ismember('Time', colNames)
                error('reliability:utils:ReliabilityData:MissingColumn', ...
                    'Table must contain a ''Time'' column.');
            end
            if ~ismember('Censored', colNames)
                error('reliability:utils:ReliabilityData:MissingColumn', ...
                    'Table must contain a ''Censored'' column.');
            end

            args = {};
            if ismember('StressLevel', colNames)
                args = [args, {'StressLevel', tbl.StressLevel}];
            end

            obj = reliability.utils.ReliabilityData( ...
                tbl.Time, tbl.Censored, args{:});
        end
    end
end
