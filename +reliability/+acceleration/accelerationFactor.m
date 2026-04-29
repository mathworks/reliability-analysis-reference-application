function result = accelerationFactor(model, stressUse, stressTest, varargin)
% accelerationFactor Calculate acceleration factor between stress levels
%
%   result = accelerationFactor('arrhenius', T_use, T_test, 'Ea', 0.7)
%   result = accelerationFactor('coffinManson', dT_use, dT_test, 'Exponent', 2.5)
%   result = accelerationFactor('black', [T_use, j_use], [T_test, j_test], ...
%                               'Ea', 0.7, 'CurrentExponent', 2)
%   result = accelerationFactor(arrheniusResult, T_use, T_test)
%
% Inputs:
%   model      - 'arrhenius', 'coffinManson', 'black', or a fitted result struct
%                (from arrhenius, coffinManson, or blackEquation)
%   stressUse  - Use condition stress (temperature in °C, or [T,j] for Black)
%   stressTest - Test condition stress
%
% Name-Value Parameters (when model is a string/char):
%   Ea              - Activation energy in eV (for Arrhenius/Black)
%   CurrentExponent - Current density exponent n (for Black)
%   Exponent        - Fatigue exponent m (for Coffin-Manson)
%
% Output:
%   result - struct with fields:
%     .AF         - Acceleration factor (life_use / life_test)
%     .model      - Model name
%     .stressUse  - Use stress
%     .stressTest - Test stress
%     .parameters - Parameters used
%
% The acceleration factor is defined as AF = life_use / life_test.
% A higher test stress produces shorter test life, so AF > 1 when the
% test is more severe than the use condition.
%
% Example:
%   r = reliability.acceleration.accelerationFactor('arrhenius', 55, 125, 'Ea', 0.7);
%   fprintf('AF = %.1f\n', r.AF);
%
% See also: reliability.acceleration.arrhenius,
%           reliability.acceleration.blackEquation,
%           reliability.acceleration.coffinManson

    k_B = 8.617e-5; % Boltzmann constant in eV/K

    % --- Parse name-value parameters ---
    ip = inputParser;
    addRequired(ip, 'model');
    addRequired(ip, 'stressUse');
    addRequired(ip, 'stressTest');
    addParameter(ip, 'Ea', [], ...
        @(x) isscalar(x) && isnumeric(x));
    addParameter(ip, 'CurrentExponent', [], ...
        @(x) isscalar(x) && isnumeric(x));
    addParameter(ip, 'Exponent', [], ...
        @(x) isscalar(x) && isnumeric(x));
    parse(ip, model, stressUse, stressTest, varargin{:});

    Ea_param = ip.Results.Ea;
    n_param  = ip.Results.CurrentExponent;
    m_param  = ip.Results.Exponent;

    % --- Determine model type and compute AF ---
    if isstruct(model)
        % Fitted result struct
        [AF, modelName, params] = computeFromStruct(model, stressUse, stressTest, k_B);
    elseif ischar(model) || isstring(model)
        modelName = lower(char(model));
        switch modelName
            case 'arrhenius'
                if isempty(Ea_param)
                    error('reliability:acceleration:accelerationFactor:MissingEa', ...
                        'Ea (activation energy) is required for the Arrhenius model.');
                end
                T_use_K  = stressUse + 273.15;
                T_test_K = stressTest + 273.15;
                AF = exp((Ea_param / k_B) * (1/T_use_K - 1/T_test_K));
                params.Ea = Ea_param;

            case 'coffinmanson'
                if isempty(m_param)
                    error('reliability:acceleration:accelerationFactor:MissingExponent', ...
                        'Exponent is required for the Coffin-Manson model.');
                end
                AF = (stressTest / stressUse)^m_param;
                params.Exponent = m_param;

            case 'black'
                if isempty(Ea_param)
                    error('reliability:acceleration:accelerationFactor:MissingEa', ...
                        'Ea is required for Black''s equation.');
                end
                if isempty(n_param)
                    error('reliability:acceleration:accelerationFactor:MissingN', ...
                        'CurrentExponent is required for Black''s equation.');
                end
                T_use_K  = stressUse(1) + 273.15;
                T_test_K = stressTest(1) + 273.15;
                j_use    = stressUse(2);
                j_test   = stressTest(2);
                AF = (j_test / j_use)^n_param * ...
                     exp((Ea_param / k_B) * (1/T_use_K - 1/T_test_K));
                params.Ea = Ea_param;
                params.CurrentExponent = n_param;

            otherwise
                error('reliability:acceleration:accelerationFactor:UnknownModel', ...
                    'Unknown model ''%s''. Use ''arrhenius'', ''coffinManson'', or ''black''.', ...
                    modelName);
        end
    else
        error('reliability:acceleration:accelerationFactor:InvalidModel', ...
            'model must be a string or a fitted result struct.');
    end

    % --- Assemble result ---
    result.AF         = AF;
    result.model      = modelName;
    result.stressUse  = stressUse;
    result.stressTest = stressTest;
    result.parameters = params;
end

%--------------------------------------------------------------------------
function [AF, modelName, params] = computeFromStruct(s, stressUse, stressTest, k_B)
% computeFromStruct Compute AF from a fitted result struct

    if isfield(s, 'activationEnergy') && isfield(s, 'currentExponent')
        % Black's equation result
        modelName = 'black';
        T_use_K  = stressUse(1) + 273.15;
        T_test_K = stressTest(1) + 273.15;
        j_use    = stressUse(2);
        j_test   = stressTest(2);
        AF = (j_test / j_use)^s.currentExponent * ...
             exp((s.activationEnergy / k_B) * (1/T_use_K - 1/T_test_K));
        params.Ea = s.activationEnergy;
        params.CurrentExponent = s.currentExponent;

    elseif isfield(s, 'activationEnergy')
        % Arrhenius result
        modelName = 'arrhenius';
        T_use_K  = stressUse + 273.15;
        T_test_K = stressTest + 273.15;
        AF = exp((s.activationEnergy / k_B) * (1/T_use_K - 1/T_test_K));
        params.Ea = s.activationEnergy;

    elseif isfield(s, 'exponent')
        % Coffin-Manson result
        modelName = 'coffinManson';
        AF = (stressTest / stressUse)^s.exponent;
        params.Exponent = s.exponent;

    else
        error('reliability:acceleration:accelerationFactor:UnrecognizedStruct', ...
            'Result struct does not match a known acceleration model.');
    end
end
