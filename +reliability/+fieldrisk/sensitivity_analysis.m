function result = sensitivity_analysis(baseline_params, accel_params, stress_dist, eval_time, options)
%SENSITIVITY_ANALYSIS Parameter sensitivity analysis for field risk.
%   result = sensitivity_analysis(baseline_params, accel_params, stress_dist, eval_time)
%   result = sensitivity_analysis(baseline_params, accel_params, stress_dist, eval_time, options)
%
%   Varies key parameters (Ea, shape, stress_mean, stress_std) by
%   ±variation_pct and measures impact on field failure probability.
%
%   Inputs:
%     baseline_params - struct with .shape, .scale
%     accel_params    - struct with .Ea, .use_temperature
%     stress_dist     - struct with .type, .mean, .std, etc.
%     eval_time       - time point (hours) at which to evaluate F_field
%     options         - struct with .variation_pct, .method (optional)

    if nargin < 5, options = struct(); end
    if ~isfield(options, 'variation_pct'), options.variation_pct = 20; end
    if ~isfield(options, 'method'), options.method = 'integration'; end

    % Determine parameters to vary
    if ~isfield(options, 'parameters')
        options.parameters = {'Ea', 'shape', 'stress_mean', 'stress_std'};
        if ~isfield(stress_dist, 'mean')
            options.parameters(strcmp(options.parameters, 'stress_mean')) = [];
        end
        if ~isfield(stress_dist, 'std')
            options.parameters(strcmp(options.parameters, 'stress_std')) = [];
        end
        if accel_params.Ea < 0.01
            options.parameters(strcmp(options.parameters, 'Ea')) = [];
        end
    end

    params_to_vary = options.parameters;
    variation_frac = options.variation_pct / 100;

    if isempty(params_to_vary)
        error('sensitivity_analysis:NoParametersToVary', ...
            'No parameters available for sensitivity analysis.');
    end

    % Baseline CDF
    baseline_cdf = computeCDF(baseline_params, accel_params, stress_dist, eval_time);

    n = numel(params_to_vary);
    param_names   = cell(n, 1);
    baseline_vals = zeros(n, 1);
    low_vals      = zeros(n, 1);
    high_vals     = zeros(n, 1);
    low_cdfs      = zeros(n, 1);
    high_cdfs     = zeros(n, 1);
    impacts       = zeros(n, 1);

    for i = 1:n
        pname = params_to_vary{i};
        param_names{i} = pname;

        % Get nominal value
        switch pname
            case 'Ea',          nominal = accel_params.Ea;
            case 'shape',       nominal = baseline_params.shape;
            case 'stress_mean', nominal = stress_dist.mean;
            case 'stress_std',  nominal = stress_dist.std;
            otherwise
                error('sensitivity_analysis:UnknownParameter', ...
                    'Unknown parameter: %s', pname);
        end

        baseline_vals(i) = nominal;
        low_vals(i)  = nominal * (1 - variation_frac);
        high_vals(i) = nominal * (1 + variation_frac);

        % Low perturbation
        [bl, al, sl] = perturbParam(baseline_params, accel_params, stress_dist, pname, low_vals(i));
        low_cdfs(i)  = computeCDF(bl, al, sl, eval_time);

        % High perturbation
        [bh, ah, sh] = perturbParam(baseline_params, accel_params, stress_dist, pname, high_vals(i));
        high_cdfs(i) = computeCDF(bh, ah, sh, eval_time);

        impacts(i) = max(abs(low_cdfs(i) - baseline_cdf), abs(high_cdfs(i) - baseline_cdf));
    end

    % Sort by impact
    [~, idx] = sort(impacts, 'descend');
    sensitivity_table = table(param_names(idx), baseline_vals(idx), ...
        low_vals(idx), high_vals(idx), low_cdfs(idx), high_cdfs(idx), impacts(idx), ...
        'VariableNames', {'Parameter','Baseline','Low','High','CDF_Low','CDF_High','Impact'});
    ranking = param_names(idx);

    result.sensitivity_table        = sensitivity_table;
    result.most_sensitive_parameter = ranking{1};
    result.ranking                  = ranking;
    result.baseline_cdf             = baseline_cdf;
    result.eval_time                = eval_time;
    result.variation_pct            = options.variation_pct;
    result.method                   = options.method;

    % Aliases expected by the old shim interface
    result.baselineRisk = baseline_cdf;
    result.baseline_risk = baseline_cdf;
    result.tornadoData  = sensitivity_table;
    result.tornado_data = sensitivity_table;
end

%--------------------------------------------------------------------------
function cdf = computeCDF(bp, ap, sd, t)
% Build alt_results and call field_failure_probability for a single time point.
    alt = struct();
    alt.use_shape          = bp.shape;
    alt.use_scale          = bp.scale;
    alt.activation_energy  = ap.Ea;
    alt.use_temperature    = ap.use_temperature;

    opts = struct('method', 'integration', 'alpha', 0.1);

    r = reliability.fieldrisk.field_failure_probability(alt, sd, t, opts);
    if numel(r.field_cdf) >= 1
        cdf = r.field_cdf(end);
    else
        cdf = r.failure_probability;
    end
end

%--------------------------------------------------------------------------
function [bout, aout, sout] = perturbParam(bin, ain, sin, pname, val)
    bout = bin; aout = ain; sout = sin;
    switch pname
        case 'Ea',          aout.Ea   = val;
        case 'shape',       bout.shape = val;
        case 'stress_mean', sout.mean  = val;
        case 'stress_std',  sout.std   = val;
    end
end
