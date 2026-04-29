classdef ReliabilityMAT < handle
    % ReliabilityMAT Programmatic reliability analysis app with tabbed UI
    %
    %   app = ReliabilityMAT.run();
    %
    % Four-module toolkit: Statistics, Life Distributions,
    % Acceleration Models, Field Risk Assessment.

    properties (Access = public)
        UIFigure              matlab.ui.Figure
        TabGroup              matlab.ui.container.TabGroup
        StatsTab              matlab.ui.container.Tab
        LifeDistTab           matlab.ui.container.Tab
        AccelerationTab       matlab.ui.container.Tab
        FieldRiskTab          matlab.ui.container.Tab

        % Cross-module state
        CurrentData
        LifeDistResult
        AccelResult
    end

    properties (Access = private)
        % --- Stats tab ---
        SS_Reliability
        SS_Confidence
        SS_Method
        SS_NumFailures
        SS_TestDuration
        SS_Shape
        SS_PriorAlpha
        SS_PriorBeta
        SS_Result

        CI_X
        CI_N
        CI_Confidence
        CI_Method
        CI_Result

        FE_A;  FE_B;  FE_C;  FE_D
        FE_Result

        BR_Failures
        BR_Total
        BR_Confidence
        BR_Result

        % --- Life Dist tab ---
        LD_Times
        LD_Censored
        LD_SummaryLabel
        LD_DistDrop
        LD_ConfField
        LD_ResultArea
        LD_Axes

        % --- Acceleration tab ---
        AC_Times
        AC_Censored
        AC_Stress
        AC_SummaryLabel
        AC_DistDrop
        AC_ConfField
        AC_UseTemp
        AC_TestTemp
        AC_EaField
        AC_ResultArea
        AC_Axes

        % --- Field Risk tab ---
        FR_StressValues
        FR_StressProbs
        FR_MissionTime
        FR_Shape
        FR_NumSim
        FR_ResultArea
        FR_Axes
    end

    % =====================================================================
    methods (Static)
        function app = run()
            app = ReliabilityMAT();
        end
    end

    % =====================================================================
    methods (Access = public)
        function obj = ReliabilityMAT()
            obj.UIFigure = uifigure('Name','ReliabilityMAT - Reliability Analysis Toolkit', ...
                'Position',[100 80 1200 800],'Resize','on');
            obj.TabGroup = uitabgroup(obj.UIFigure,'Position',[0 0 1200 800]);
            obj.StatsTab       = uitab(obj.TabGroup,'Title','Reliability Statistics');
            obj.LifeDistTab    = uitab(obj.TabGroup,'Title','Life Distributions');
            obj.AccelerationTab= uitab(obj.TabGroup,'Title','Acceleration Models');
            obj.FieldRiskTab   = uitab(obj.TabGroup,'Title','Field Risk');

            obj.buildStatsTab();
            obj.buildLifeDistTab();
            obj.buildAccelerationTab();
            obj.buildFieldRiskTab();
        end

        function delete(obj)
            if isvalid(obj.UIFigure)
                delete(obj.UIFigure);
            end
        end
    end

    % =====================================================================
    methods (Access = private)

        % =================================================================
        %  TAB 1 — RELIABILITY STATISTICS
        % =================================================================
        function buildStatsTab(obj)
            g = uigridlayout(obj.StatsTab,[2 2],'Padding',8,'ColumnSpacing',8,'RowSpacing',8);

            % --- Panel 1: Sample Size ---
            p1 = uipanel(g,'Title','Sample Size Determination');
            p1.Layout.Row = 1; p1.Layout.Column = 1;
            g1 = uigridlayout(p1,[10 2],'RowHeight',repmat({28},1,10),'ColumnWidth',{'1x','1x'},'Padding',6,'RowSpacing',4);

            uilabel(g1,'Text','Reliability:');          obj.SS_Reliability  = uispinner(g1,'Value',0.99,'Limits',[0.5 0.99999],'Step',0.01,'ValueDisplayFormat','%.5f');
            uilabel(g1,'Text','Confidence:');            obj.SS_Confidence   = uispinner(g1,'Value',0.90,'Limits',[0.5 0.99999],'Step',0.05,'ValueDisplayFormat','%.4f');
            uilabel(g1,'Text','Method:');                obj.SS_Method       = uidropdown(g1,'Items',{'Classical','Bayesian'},'ValueChangedFcn',@(s,e)obj.onSSMethodChanged());
            uilabel(g1,'Text','Allowable Failures:');    obj.SS_NumFailures  = uispinner(g1,'Value',0,'Limits',[0 100],'Step',1);
            uilabel(g1,'Text','Test Duration Ratio:');   obj.SS_TestDuration = uispinner(g1,'Value',1.0,'Limits',[0.01 100],'Step',0.5,'ValueDisplayFormat','%.2f');
            uilabel(g1,'Text','Weibull Shape (β):');     obj.SS_Shape        = uispinner(g1,'Value',1.0,'Limits',[0.1 20],'Step',0.1,'ValueDisplayFormat','%.2f');
            uilabel(g1,'Text','Prior α:');               obj.SS_PriorAlpha   = uispinner(g1,'Value',1,'Limits',[0.01 1000],'Step',1,'Enable','off');
            uilabel(g1,'Text','Prior β:');               obj.SS_PriorBeta    = uispinner(g1,'Value',1,'Limits',[0.01 1000],'Step',1,'Enable','off');
            btn = uibutton(g1,'Text','Calculate Sample Size','ButtonPushedFcn',@(s,e)obj.onCalcSampleSize());
            btn.Layout.Column = [1 2];
            obj.SS_Result = uitextarea(g1,'Editable','off','FontName','FixedWidth');
            obj.SS_Result.Layout.Column = [1 2];

            % --- Panel 2: Confidence Intervals ---
            p2 = uipanel(g,'Title','Confidence Intervals for Proportions');
            p2.Layout.Row = 1; p2.Layout.Column = 2;
            g2 = uigridlayout(p2,[7 2],'RowHeight',repmat({28},1,7),'ColumnWidth',{'1x','1x'},'Padding',6,'RowSpacing',4);

            uilabel(g2,'Text','Successes (x):');   obj.CI_X          = uispinner(g2,'Value',5,'Limits',[0 1e8],'Step',1);
            uilabel(g2,'Text','Trials (n):');      obj.CI_N          = uispinner(g2,'Value',100,'Limits',[1 1e8],'Step',1);
            uilabel(g2,'Text','Confidence:');       obj.CI_Confidence = uispinner(g2,'Value',0.95,'Limits',[0.5 0.9999],'Step',0.05,'ValueDisplayFormat','%.4f');
            uilabel(g2,'Text','Method:');           obj.CI_Method     = uidropdown(g2,'Items',{'Clopper-Pearson','Wilson','Agresti-Coull'});
            btn2 = uibutton(g2,'Text','Calculate CI','ButtonPushedFcn',@(s,e)obj.onCalcCI());
            btn2.Layout.Column = [1 2];
            obj.CI_Result = uitextarea(g2,'Editable','off','FontName','FixedWidth');
            obj.CI_Result.Layout.Row = [6 7]; obj.CI_Result.Layout.Column = [1 2];

            % --- Panel 3: Fisher Exact ---
            p3 = uipanel(g,'Title','Fisher''s Exact Test (2×2)');
            p3.Layout.Row = 2; p3.Layout.Column = 1;
            g3 = uigridlayout(p3,[6 2],'RowHeight',repmat({28},1,6),'ColumnWidth',{'1x','1x'},'Padding',6,'RowSpacing',4);

            uilabel(g3,'Text','a (row1,col1):'); obj.FE_A = uispinner(g3,'Value',8,'Limits',[0 1e6],'Step',1);
            uilabel(g3,'Text','b (row1,col2):'); obj.FE_B = uispinner(g3,'Value',1,'Limits',[0 1e6],'Step',1);
            uilabel(g3,'Text','c (row2,col1):'); obj.FE_C = uispinner(g3,'Value',1,'Limits',[0 1e6],'Step',1);
            uilabel(g3,'Text','d (row2,col2):'); obj.FE_D = uispinner(g3,'Value',8,'Limits',[0 1e6],'Step',1);
            btn3 = uibutton(g3,'Text','Run Fisher Test','ButtonPushedFcn',@(s,e)obj.onFisherTest());
            btn3.Layout.Column = [1 2];
            obj.FE_Result = uitextarea(g3,'Editable','off','FontName','FixedWidth');
            obj.FE_Result.Layout.Column = [1 2];

            % --- Panel 4: Binomial Reliability ---
            p4 = uipanel(g,'Title','Binomial Reliability');
            p4.Layout.Row = 2; p4.Layout.Column = 2;
            g4 = uigridlayout(p4,[6 2],'RowHeight',repmat({28},1,6),'ColumnWidth',{'1x','1x'},'Padding',6,'RowSpacing',4);

            uilabel(g4,'Text','Failures:');    obj.BR_Failures   = uispinner(g4,'Value',0,'Limits',[0 1e8],'Step',1);
            uilabel(g4,'Text','Total:');       obj.BR_Total      = uispinner(g4,'Value',100,'Limits',[1 1e8],'Step',1);
            uilabel(g4,'Text','Confidence:');  obj.BR_Confidence = uispinner(g4,'Value',0.90,'Limits',[0.5 0.9999],'Step',0.05,'ValueDisplayFormat','%.4f');
            uibutton(g4,'Text','Calculate','ButtonPushedFcn',@(s,e)obj.onCalcBinomial());
            uilabel(g4,'Text','');
            obj.BR_Result = uitextarea(g4,'Editable','off','FontName','FixedWidth');
            obj.BR_Result.Layout.Column = [1 2];
        end

        % =================================================================
        %  TAB 2 — LIFE DISTRIBUTIONS
        % =================================================================
        function buildLifeDistTab(obj)
            g = uigridlayout(obj.LifeDistTab,[1 2],'ColumnWidth',{320,'1x'},'Padding',8);

            % Left panel — inputs
            pL = uipanel(g,'Title','Data & Controls');
            gL = uigridlayout(pL,[14 2],'RowHeight',[{28},{28},{28},{28},{28},{28},{28},{28},{28},{28},{28},{28},{'1x'},{28}],...
                'ColumnWidth',{'1x','1x'},'Padding',6,'RowSpacing',4);

            btn_imp = uibutton(gL,'Text','Import Data...','ButtonPushedFcn',@(s,e)obj.onLDImport());
            btn_imp.Layout.Column = 1;
            btn_demo = uibutton(gL,'Text','Load Demo Data','ButtonPushedFcn',@(s,e)obj.onLDDemo());
            btn_demo.Layout.Column = 2;

            obj.LD_SummaryLabel = uilabel(gL,'Text','No data loaded','WordWrap','on');
            obj.LD_SummaryLabel.Layout.Column = [1 2];

            uilabel(gL,'Text',''); uilabel(gL,'Text','');  % spacer

            uilabel(gL,'Text','Distribution:');
            obj.LD_DistDrop = uidropdown(gL,'Items',{'Weibull','Lognormal','Exponential'});

            uilabel(gL,'Text','Confidence:');
            obj.LD_ConfField = uispinner(gL,'Value',0.90,'Limits',[0.5 0.999],'Step',0.05,'ValueDisplayFormat','%.3f');

            btn_fit = uibutton(gL,'Text','Fit Distribution','ButtonPushedFcn',@(s,e)obj.onLDFit());
            btn_fit.Layout.Column = [1 2];
            btn_cmp = uibutton(gL,'Text','Compare All Distributions','ButtonPushedFcn',@(s,e)obj.onLDCompare());
            btn_cmp.Layout.Column = [1 2];
            btn_km  = uibutton(gL,'Text','Kaplan-Meier Estimate','ButtonPushedFcn',@(s,e)obj.onLDKaplanMeier());
            btn_km.Layout.Column = [1 2];
            btn_pp  = uibutton(gL,'Text','Probability Plot','ButtonPushedFcn',@(s,e)obj.onLDProbPlot());
            btn_pp.Layout.Column = [1 2];

            btn_store = uibutton(gL,'Text','Store Result → Acceleration Tab','ButtonPushedFcn',@(s,e)obj.onLDStore());
            btn_store.Layout.Column = [1 2];

            obj.LD_ResultArea = uitextarea(gL,'Editable','off','FontName','FixedWidth');
            obj.LD_ResultArea.Layout.Column = [1 2];

            uilabel(gL,'Text',''); uilabel(gL,'Text','');

            % Right panel — results + plot
            pR = uipanel(g,'Title','Results');
            gR = uigridlayout(pR,[1 1],'Padding',6);
            obj.LD_Axes = uiaxes(gR);
            title(obj.LD_Axes,''); xlabel(obj.LD_Axes,''); ylabel(obj.LD_Axes,'');
        end

        % =================================================================
        %  TAB 3 — ACCELERATION MODELS
        % =================================================================
        function buildAccelerationTab(obj)
            g = uigridlayout(obj.AccelerationTab,[1 2],'ColumnWidth',{340,'1x'},'Padding',8);

            pL = uipanel(g,'Title','ALT Data & Controls');
            gL = uigridlayout(pL,[16 2],'RowHeight',[repmat({28},1,14),{'1x'},{28}], ...
                'ColumnWidth',{'1x','1x'},'Padding',6,'RowSpacing',4);

            btn_imp = uibutton(gL,'Text','Import ALT Data...','ButtonPushedFcn',@(s,e)obj.onACImport());
            btn_imp.Layout.Column = 1;
            btn_demo = uibutton(gL,'Text','Load Demo ALT','ButtonPushedFcn',@(s,e)obj.onACDemo());
            btn_demo.Layout.Column = 2;

            obj.AC_SummaryLabel = uilabel(gL,'Text','No ALT data loaded','WordWrap','on');
            obj.AC_SummaryLabel.Layout.Column = [1 2];

            uilabel(gL,'Text',''); uilabel(gL,'Text','');

            uilabel(gL,'Text','Distribution:');
            obj.AC_DistDrop = uidropdown(gL,'Items',{'Weibull','Lognormal'});

            uilabel(gL,'Text','Confidence:');
            obj.AC_ConfField = uispinner(gL,'Value',0.90,'Limits',[0.5 0.999],'Step',0.05,'ValueDisplayFormat','%.3f');

            btn_arr = uibutton(gL,'Text','Fit Arrhenius Model','ButtonPushedFcn',@(s,e)obj.onACFitArrhenius());
            btn_arr.Layout.Column = [1 2];

            btn_shape = uibutton(gL,'Text','Common Shape Test','ButtonPushedFcn',@(s,e)obj.onACCommonShape());
            btn_shape.Layout.Column = [1 2];

            uilabel(gL,'Text',''); uilabel(gL,'Text','');

            uilabel(gL,'Text','Use Temp (°C):');
            obj.AC_UseTemp = uispinner(gL,'Value',55,'Limits',[-40 300],'Step',5);
            uilabel(gL,'Text','Test Temp (°C):');
            obj.AC_TestTemp = uispinner(gL,'Value',125,'Limits',[-40 500],'Step',5);
            uilabel(gL,'Text','Ea (eV):');
            obj.AC_EaField = uispinner(gL,'Value',0.7,'Limits',[0.01 3],'Step',0.05,'ValueDisplayFormat','%.3f');

            btn_af = uibutton(gL,'Text','Calculate AF','ButtonPushedFcn',@(s,e)obj.onACCalcAF());
            btn_af.Layout.Column = [1 2];

            obj.AC_ResultArea = uitextarea(gL,'Editable','off','FontName','FixedWidth');
            obj.AC_ResultArea.Layout.Column = [1 2];

            uilabel(gL,'Text',''); uilabel(gL,'Text','');

            pR = uipanel(g,'Title','Arrhenius Plot');
            gR = uigridlayout(pR,[1 1],'Padding',6);
            obj.AC_Axes = uiaxes(gR);
            title(obj.AC_Axes,''); xlabel(obj.AC_Axes,'1/T (1/K)'); ylabel(obj.AC_Axes,'ln(Life)');
        end

        % =================================================================
        %  TAB 4 — FIELD RISK
        % =================================================================
        function buildFieldRiskTab(obj)
            g = uigridlayout(obj.FieldRiskTab,[1 2],'ColumnWidth',{360,'1x'},'Padding',8);

            pL = uipanel(g,'Title','Field Risk Controls');
            gL = uigridlayout(pL,[14 2],'RowHeight',[repmat({28},1,12),{'1x'},{28}], ...
                'ColumnWidth',{'1x','1x'},'Padding',6,'RowSpacing',4);

            uilabel(gL,'Text','Stress Values (comma-sep):');
            obj.FR_StressValues = uieditfield(gL,'Value','25, 55, 85');

            uilabel(gL,'Text','Probabilities (comma-sep):');
            obj.FR_StressProbs = uieditfield(gL,'Value','0.5, 0.3, 0.2');

            uilabel(gL,'Text','Mission Time:');
            obj.FR_MissionTime = uispinner(gL,'Value',50000,'Limits',[1 1e9],'Step',1000);

            uilabel(gL,'Text','Weibull Shape (β):');
            obj.FR_Shape = uispinner(gL,'Value',2.0,'Limits',[0.1 20],'Step',0.1,'ValueDisplayFormat','%.2f');

            uilabel(gL,'Text','MC Simulations:');
            obj.FR_NumSim = uispinner(gL,'Value',10000,'Limits',[100 1e6],'Step',1000);

            uilabel(gL,'Text',''); uilabel(gL,'Text','');

            btn_fp = uibutton(gL,'Text','Field Failure Probability','ButtonPushedFcn',@(s,e)obj.onFRFieldProb());
            btn_fp.Layout.Column = [1 2];
            btn_mc = uibutton(gL,'Text','Monte Carlo Simulation','ButtonPushedFcn',@(s,e)obj.onFRMonteCarlo());
            btn_mc.Layout.Column = [1 2];
            btn_sa = uibutton(gL,'Text','Sensitivity Analysis','ButtonPushedFcn',@(s,e)obj.onFRSensitivity());
            btn_sa.Layout.Column = [1 2];
            btn_proj = uibutton(gL,'Text','Use Condition Projection','ButtonPushedFcn',@(s,e)obj.onFRProjection());
            btn_proj.Layout.Column = [1 2];

            obj.FR_ResultArea = uitextarea(gL,'Editable','off','FontName','FixedWidth');
            obj.FR_ResultArea.Layout.Column = [1 2];

            uilabel(gL,'Text',''); uilabel(gL,'Text','');

            pR = uipanel(g,'Title','Visualization');
            gR = uigridlayout(pR,[1 1],'Padding',6);
            obj.FR_Axes = uiaxes(gR);
            title(obj.FR_Axes,''); xlabel(obj.FR_Axes,''); ylabel(obj.FR_Axes,'');
        end

        % =================================================================
        %  STATS CALLBACKS
        % =================================================================
        function onSSMethodChanged(obj)
            isBayes = strcmp(obj.SS_Method.Value,'Bayesian');
            if isBayes
                obj.SS_PriorAlpha.Enable = 'on';
                obj.SS_PriorBeta.Enable  = 'on';
            else
                obj.SS_PriorAlpha.Enable = 'off';
                obj.SS_PriorBeta.Enable  = 'off';
            end
        end

        function onCalcSampleSize(obj, ~)
            try
                R = obj.SS_Reliability.Value;
                C = obj.SS_Confidence.Value;
                m = lower(obj.SS_Method.Value);
                args = {'Method', m, ...
                    'NumFailures', obj.SS_NumFailures.Value, ...
                    'TestDuration', obj.SS_TestDuration.Value, ...
                    'Shape', obj.SS_Shape.Value};
                if strcmp(m,'bayesian')
                    args = [args, 'PriorAlpha', obj.SS_PriorAlpha.Value, ...
                        'PriorBeta', obj.SS_PriorBeta.Value];
                end
                result = reliability.stats.sampleSize(R, C, args{:});
                txt = sprintf(['Required Sample Size: %d\n' ...
                    '─────────────────────────\n' ...
                    'Method:      %s\n' ...
                    'Reliability: %.5f\n' ...
                    'Confidence:  %.4f\n' ...
                    'Failures:    %d'], ...
                    result.n, result.method, result.reliability, result.confidence, result.numFailures);
                obj.SS_Result.Value = txt;
            catch ex
                obj.SS_Result.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onCalcCI(obj, ~)
            try
                x = obj.CI_X.Value;
                n = obj.CI_N.Value;
                c = obj.CI_Confidence.Value;
                mMap = struct('ClopperMinusPearson','clopper-pearson','Wilson','wilson','AgrestiMinusCoull','agresti-coull');
                raw = strrep(obj.CI_Method.Value,'-','Minus');
                m = mMap.(raw);
                result = reliability.stats.confidenceInterval(x, n, c, 'Method', m);
                txt = sprintf(['Confidence Interval\n' ...
                    '─────────────────────────\n' ...
                    'Method:     %s\n' ...
                    'Estimate:   %.6f\n' ...
                    'Lower:      %.6f\n' ...
                    'Upper:      %.6f\n' ...
                    'Width:      %.6f\n' ...
                    'Confidence: %.4f'], ...
                    result.method, result.estimate, result.lower, result.upper, ...
                    result.upper-result.lower, result.confidence);
                obj.CI_Result.Value = txt;
            catch ex
                obj.CI_Result.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onFisherTest(obj, ~)
            try
                t = [obj.FE_A.Value obj.FE_B.Value; obj.FE_C.Value obj.FE_D.Value];
                result = reliability.stats.fisherExactTest(t);
                if result.pValue < 0.05
                    interp = 'SIGNIFICANT (p < 0.05)';
                else
                    interp = 'Not significant (p >= 0.05)';
                end
                txt = sprintf(['Fisher''s Exact Test\n' ...
                    '─────────────────────────\n' ...
                    'p-value (two-sided): %.6f\n' ...
                    'p-value (left):      %.6f\n' ...
                    'p-value (right):     %.6f\n' ...
                    'Odds Ratio:          %.4f\n' ...
                    '\nInterpretation: %s'], ...
                    result.pValue, result.pValueLeft, result.pValueRight, ...
                    result.oddsRatio, interp);
                obj.FE_Result.Value = txt;
            catch ex
                obj.FE_Result.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onCalcBinomial(obj, ~)
            try
                f = obj.BR_Failures.Value;
                n = obj.BR_Total.Value;
                c = obj.BR_Confidence.Value;
                result = reliability.stats.binomialReliability(f, n, 'Confidence', c);
                txt = sprintf(['Binomial Reliability\n' ...
                    '─────────────────────────\n' ...
                    'Reliability:  %.6f\n' ...
                    'Lower Bound:  %.6f\n' ...
                    'Upper Bound:  %.6f\n' ...
                    'PPM:          %.0f\n' ...
                    'DPMO:         %.0f\n' ...
                    'Confidence:   %.4f'], ...
                    result.reliability, result.lowerReliability, result.upperReliability, ...
                    result.ppm, result.dpmo, result.confidence);
                obj.BR_Result.Value = txt;
            catch ex
                obj.BR_Result.Value = sprintf('Error: %s', ex.message);
            end
        end

        % =================================================================
        %  LIFE DISTRIBUTION CALLBACKS
        % =================================================================
        function onLDImport(obj, ~)
            [file, path] = uigetfile({'*.csv;*.xlsx;*.xls','Data Files'});
            if isequal(file, 0); return; end
            try
                filepath = fullfile(path, file);
                tbl = readtable(filepath);
                cols = tbl.Properties.VariableNames;
                timeCol = cols{1};
                censCol = cols{2};
                obj.LD_Times = tbl.(timeCol);
                obj.LD_Censored = logical(tbl.(censCol));
                obj.LD_SummaryLabel.Text = sprintf('Loaded: %s\nn=%d | %d failures | %d censored', ...
                    file, numel(obj.LD_Times), sum(~obj.LD_Censored), sum(obj.LD_Censored));
            catch ex
                obj.LD_SummaryLabel.Text = sprintf('Import error: %s', ex.message);
            end
        end

        function onLDDemo(obj, ~)
            rng(42);
            obj.LD_Times = wblrnd(1000, 2, 80, 1);
            censorTime = 900;
            obj.LD_Censored = obj.LD_Times > censorTime;
            obj.LD_Times = min(obj.LD_Times, censorTime);
            obj.LD_SummaryLabel.Text = sprintf('Demo Weibull data loaded\nn=%d | %d failures | %d censored', ...
                numel(obj.LD_Times), sum(~obj.LD_Censored), sum(obj.LD_Censored));
        end

        function onLDFit(obj, ~)
            if isempty(obj.LD_Times)
                obj.LD_ResultArea.Value = 'Load data first.'; return;
            end
            try
                dist = obj.LD_DistDrop.Value;
                conf = obj.LD_ConfField.Value;
                switch dist
                    case 'Weibull'
                        result = reliability.lifedist.fitWeibull(obj.LD_Times, obj.LD_Censored, 'Confidence', conf);
                        txt = sprintf(['Weibull MLE Fit\n' ...
                            '─────────────────────────\n' ...
                            'Shape (β):  %.4f [%.4f, %.4f]\n' ...
                            'Scale (η):  %.2f [%.2f, %.2f]\n' ...
                            'Log-Lik:    %.2f\n' ...
                            'AIC:        %.2f\n' ...
                            'BIC:        %.2f\n' ...
                            'n=%d  failures=%d  censored=%d'], ...
                            result.shape, result.shapeBounds(1), result.shapeBounds(2), ...
                            result.scale, result.scaleBounds(1), result.scaleBounds(2), ...
                            result.logLikelihood, result.AIC, result.BIC, ...
                            result.nTotal, result.nFailed, result.nCensored);
                    case 'Lognormal'
                        result = reliability.lifedist.fitLognormal(obj.LD_Times, obj.LD_Censored, 'Confidence', conf);
                        txt = sprintf(['Lognormal MLE Fit\n' ...
                            '─────────────────────────\n' ...
                            'μ:          %.4f [%.4f, %.4f]\n' ...
                            'σ:          %.4f [%.4f, %.4f]\n' ...
                            'Median:     %.2f\n' ...
                            'Log-Lik:    %.2f\n' ...
                            'AIC:        %.2f\n' ...
                            'BIC:        %.2f'], ...
                            result.mu, result.muBounds(1), result.muBounds(2), ...
                            result.sigma, result.sigmaBounds(1), result.sigmaBounds(2), ...
                            result.medianLife, result.logLikelihood, result.AIC, result.BIC);
                    case 'Exponential'
                        result = reliability.lifedist.fitExponential(obj.LD_Times, obj.LD_Censored, 'Confidence', conf);
                        txt = sprintf(['Exponential MLE Fit\n' ...
                            '─────────────────────────\n' ...
                            'Rate (λ):   %.6f [%.6f, %.6f]\n' ...
                            'Mean Life:  %.2f [%.2f, %.2f]\n' ...
                            'Log-Lik:    %.2f\n' ...
                            'AIC:        %.2f\n' ...
                            'BIC:        %.2f'], ...
                            result.rate, result.rateBounds(1), result.rateBounds(2), ...
                            result.meanLife, result.meanLifeBounds(1), result.meanLifeBounds(2), ...
                            result.logLikelihood, result.AIC, result.BIC);
                end
                obj.LifeDistResult = result;
                obj.LD_ResultArea.Value = txt;
            catch ex
                obj.LD_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onLDCompare(obj, ~)
            if isempty(obj.LD_Times)
                obj.LD_ResultArea.Value = 'Load data first.'; return;
            end
            try
                comp = reliability.lifedist.compareDistributions(obj.LD_Times, obj.LD_Censored, ...
                    'Confidence', obj.LD_ConfField.Value);
                lines = {'Distribution Comparison'; '─────────────────────────────────────────'};
                lines{end+1} = sprintf('%-14s %10s %10s %8s','Distribution','AIC','BIC','Weight');
                for i = 1:numel(comp.names)
                    lines{end+1} = sprintf('%-14s %10.1f %10.1f %8.4f', ...
                        comp.names{i}, comp.AIC(i), comp.BIC(i), comp.akaikeWeights(i)); %#ok<AGROW>
                end
                lines{end+1} = '';
                lines{end+1} = sprintf('Best by AIC: %s', comp.bestByAIC);
                lines{end+1} = sprintf('Best by BIC: %s', comp.bestByBIC);
                obj.LD_ResultArea.Value = strjoin(lines, newline);

                % Bar chart
                cla(obj.LD_Axes);
                bar(obj.LD_Axes, comp.akaikeWeights);
                obj.LD_Axes.XTickLabel = comp.names;
                ylabel(obj.LD_Axes, 'Akaike Weight');
                title(obj.LD_Axes, 'Distribution Comparison');
            catch ex
                obj.LD_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onLDKaplanMeier(obj, ~)
            if isempty(obj.LD_Times)
                obj.LD_ResultArea.Value = 'Load data first.'; return;
            end
            try
                km = reliability.lifedist.kaplanMeier(obj.LD_Times, obj.LD_Censored, ...
                    'Confidence', obj.LD_ConfField.Value);
                txt = sprintf(['Kaplan-Meier Estimate\n' ...
                    '─────────────────────────\n' ...
                    'Median Survival: %.2f\n' ...
                    'Observations:    %d\n' ...
                    'Events:          %d'], ...
                    km.medianSurvival, sum(km.atRisk(1)), sum(km.events));
                obj.LD_ResultArea.Value = txt;

                % Step plot
                cla(obj.LD_Axes);
                stairs(obj.LD_Axes, km.time, km.survival, 'b-', 'LineWidth', 2);
                hold(obj.LD_Axes, 'on');
                stairs(obj.LD_Axes, km.time, km.lower, 'b--', 'LineWidth', 1);
                stairs(obj.LD_Axes, km.time, km.upper, 'b--', 'LineWidth', 1);
                hold(obj.LD_Axes, 'off');
                xlabel(obj.LD_Axes, 'Time');
                ylabel(obj.LD_Axes, 'Survival Probability');
                title(obj.LD_Axes, 'Kaplan-Meier Survival Curve');
                legend(obj.LD_Axes, 'S(t)', 'Lower CI', 'Upper CI', 'Location', 'best');
            catch ex
                obj.LD_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onLDProbPlot(obj, ~)
            if isempty(obj.LD_Times)
                obj.LD_ResultArea.Value = 'Load data first.'; return;
            end
            try
                dist = obj.LD_DistDrop.Value;
                cla(obj.LD_Axes);
                reliability.lifedist.probabilityPlot(obj.LD_Times, obj.LD_Censored, dist, ...
                    'Confidence', obj.LD_ConfField.Value, 'Axes', obj.LD_Axes);
                obj.LD_ResultArea.Value = sprintf('%s probability plot created.', dist);
            catch ex
                obj.LD_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onLDStore(obj, ~)
            if isempty(obj.LifeDistResult)
                obj.LD_ResultArea.Value = 'Fit a distribution first.';
            else
                obj.LD_ResultArea.Value = 'Life distribution result stored for cross-module use.';
            end
        end

        % =================================================================
        %  ACCELERATION CALLBACKS
        % =================================================================
        function onACImport(obj, ~)
            [file, path] = uigetfile({'*.csv;*.xlsx;*.xls','Data Files'});
            if isequal(file, 0); return; end
            try
                filepath = fullfile(path, file);
                tbl = readtable(filepath);
                cols = tbl.Properties.VariableNames;
                % Expect columns: ID, Temperature, Time, Censored (or similar)
                % Try common patterns
                timeCol = ''; censCol = ''; stressCol = '';
                for c = 1:numel(cols)
                    cl = lower(cols{c});
                    if contains(cl,'time') || contains(cl,'cycle') || contains(cl,'life')
                        timeCol = cols{c};
                    elseif contains(cl,'censor') || contains(cl,'status')
                        censCol = cols{c};
                    elseif contains(cl,'temp') || contains(cl,'stress')
                        stressCol = cols{c};
                    end
                end
                if isempty(timeCol) || isempty(censCol) || isempty(stressCol)
                    % Fallback to positional
                    if width(tbl) >= 4
                        timeCol = cols{3}; censCol = cols{4}; stressCol = cols{2};
                    else
                        timeCol = cols{1}; censCol = cols{2}; stressCol = cols{3};
                    end
                end
                obj.AC_Times = tbl.(timeCol);
                obj.AC_Censored = logical(tbl.(censCol));
                obj.AC_Stress = tbl.(stressCol);
                levels = unique(obj.AC_Stress);
                obj.AC_SummaryLabel.Text = sprintf('Loaded: %s\nn=%d | %d levels: %s', ...
                    file, numel(obj.AC_Times), numel(levels), num2str(levels'));
            catch ex
                obj.AC_SummaryLabel.Text = sprintf('Import error: %s', ex.message);
            end
        end

        function onACDemo(obj, ~)
            rng(100);
            kB = 8.617e-5; Ea = 0.7; A = 1e-8; beta = 2.0;
            temps = [85, 105, 125];
            obj.AC_Times = []; obj.AC_Censored = []; obj.AC_Stress = [];
            for i = 1:3
                T_K = temps(i) + 273.15;
                eta = A * exp(Ea/(kB*T_K));
                t = wblrnd(eta, beta, 20, 1);
                obj.AC_Times = [obj.AC_Times; t];
                obj.AC_Censored = [obj.AC_Censored; false(20,1)];
                obj.AC_Stress = [obj.AC_Stress; repmat(temps(i),20,1)];
            end
            obj.AC_SummaryLabel.Text = sprintf('Demo ALT data loaded\nn=60 | 3 temps: 85, 105, 125°C');
        end

        function onACFitArrhenius(obj, ~)
            if isempty(obj.AC_Times)
                obj.AC_ResultArea.Value = 'Load ALT data first.'; return;
            end
            try
                data = reliability.utils.ReliabilityData(obj.AC_Times, obj.AC_Censored, ...
                    'StressLevel', obj.AC_Stress, 'StressType', 'Temperature_C');
                result = reliability.acceleration.arrhenius(data, ...
                    'Distribution', obj.AC_DistDrop.Value, ...
                    'Confidence', obj.AC_ConfField.Value);
                obj.AccelResult = result;
                txt = sprintf(['Arrhenius Model Fit\n' ...
                    '─────────────────────────\n' ...
                    'Ea:      %.4f eV [%.4f, %.4f]\n' ...
                    'ln(A):   %.4f\n' ...
                    'R²:      %.4f\n'], ...
                    result.activationEnergy, result.eaBounds(1), result.eaBounds(2), ...
                    result.preExponential, result.rSquared);
                levels = unique(obj.AC_Stress);
                for i = 1:numel(levels)
                    life_pred = result.model(levels(i));
                    txt = sprintf('%sLife at %d°C: %.1f\n', txt, levels(i), life_pred);
                end
                obj.AC_ResultArea.Value = txt;

                % Arrhenius plot
                cla(obj.AC_Axes);
                kB = 8.617e-5;
                T_K = levels + 273.15;
                invT = 1 ./ T_K;
                lnLife = log(result.lifeValues);
                plot(obj.AC_Axes, invT, lnLife, 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'r');
                hold(obj.AC_Axes, 'on');
                invT_fit = linspace(min(invT)*0.98, max(invT)*1.02, 100);
                T_fit = 1./invT_fit - 273.15;
                lnLife_fit = log(arrayfun(result.model, T_fit));
                plot(obj.AC_Axes, invT_fit, lnLife_fit, 'b-', 'LineWidth', 2);
                hold(obj.AC_Axes, 'off');
                xlabel(obj.AC_Axes, '1/T (1/K)');
                ylabel(obj.AC_Axes, 'ln(Life)');
                title(obj.AC_Axes, sprintf('Arrhenius Plot (Ea=%.3f eV)', result.activationEnergy));
                legend(obj.AC_Axes, 'Data', 'Fit', 'Location', 'best');
            catch ex
                obj.AC_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onACCommonShape(obj, ~)
            if isempty(obj.AC_Times)
                obj.AC_ResultArea.Value = 'Load ALT data first.'; return;
            end
            try
                data = reliability.utils.ReliabilityData(obj.AC_Times, obj.AC_Censored, ...
                    'StressLevel', obj.AC_Stress);
                result = reliability.acceleration.commonShapeTest(data);
                if result.reject
                    verdict = 'REJECTED — shapes differ significantly';
                else
                    verdict = 'ACCEPTED — common shape is reasonable';
                end
                txt = sprintf(['Common Shape Test\n' ...
                    '─────────────────────────\n' ...
                    'Test Statistic: %.4f\n' ...
                    'p-value:        %.4f\n' ...
                    'df:             %d\n' ...
                    'Common Shape:   %.4f\n' ...
                    '\nVerdict: %s\n\nIndividual shapes:'], ...
                    result.testStatistic, result.pValue, result.degreesOfFreedom, ...
                    result.commonShape, verdict);
                for i = 1:numel(result.stressLevels)
                    txt = sprintf('%s\n  Level %.0f: β = %.4f', txt, ...
                        result.stressLevels(i), result.individualShapes(i));
                end
                obj.AC_ResultArea.Value = txt;
            catch ex
                obj.AC_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onACCalcAF(obj, ~)
            try
                Tuse = obj.AC_UseTemp.Value;
                Ttest = obj.AC_TestTemp.Value;
                if ~isempty(obj.AccelResult)
                    result = reliability.acceleration.accelerationFactor(obj.AccelResult, Tuse, Ttest);
                else
                    Ea = obj.AC_EaField.Value;
                    result = reliability.acceleration.accelerationFactor('arrhenius', Tuse, Ttest, 'Ea', Ea);
                end
                txt = sprintf(['Acceleration Factor\n' ...
                    '─────────────────────────\n' ...
                    'AF = %.2f×\n' ...
                    'Use:  %d°C\n' ...
                    'Test: %d°C'], ...
                    result.AF, Tuse, Ttest);
                obj.AC_ResultArea.Value = txt;
            catch ex
                obj.AC_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

        % =================================================================
        %  FIELD RISK CALLBACKS
        % =================================================================
        function getAltResult(obj, altResult)
            if ~isempty(obj.AccelResult)
                altResult = obj.AccelResult;
            end
        end

        function altResult = getOrBuildAltResult(obj)
            if ~isempty(obj.AccelResult)
                altResult = obj.AccelResult;
            else
                kB = 8.617e-5;
                Ea = 0.7;
                altResult = struct();
                altResult.activationEnergy = Ea;
                altResult.eaBounds = [0.6, 0.8];
                altResult.model = @(T) exp(log(1e-8) + Ea/(kB*(T+273.15)));
            end
        end

        function stressDist = parseStressDist(obj)
            vals = str2num(obj.FR_StressValues.Value); %#ok<ST2NM>
            probs = str2num(obj.FR_StressProbs.Value); %#ok<ST2NM>
            probs = probs / sum(probs);
            stressDist = struct('type','discrete','values',vals,'probabilities',probs);
        end

        function onFRFieldProb(obj, ~)
            try
                altResult = obj.getOrBuildAltResult();
                stressDist = obj.parseStressDist();
                mt = obj.FR_MissionTime.Value;
                sh = obj.FR_Shape.Value;
                result = reliability.fieldrisk.fieldFailureProbability(altResult, stressDist, ...
                    'MissionTime', mt, 'Shape', sh);
                txt = sprintf(['Field Failure Probability\n' ...
                    '─────────────────────────\n' ...
                    'Failure Prob:  %.8f\n' ...
                    'Reliability:   %.8f\n' ...
                    'PPM:           %.1f\n' ...
                    'Mission Time:  %.0f'], ...
                    result.failureProbability, result.reliability, result.ppm, mt);
                obj.FR_ResultArea.Value = txt;

                % Bar chart of stress contributions
                cla(obj.FR_Axes);
                if isfield(result, 'stressContributions') && ~isempty(result.stressContributions)
                    bar(obj.FR_Axes, stressDist.values, result.stressContributions);
                    xlabel(obj.FR_Axes, 'Stress Level');
                    ylabel(obj.FR_Axes, 'Failure Contribution');
                    title(obj.FR_Axes, 'Stress Contributions to Field Risk');
                end
            catch ex
                obj.FR_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onFRMonteCarlo(obj, ~)
            try
                altResult = obj.getOrBuildAltResult();
                stressDist = obj.parseStressDist();
                mt = obj.FR_MissionTime.Value;
                sh = obj.FR_Shape.Value;
                nSim = obj.FR_NumSim.Value;
                result = reliability.fieldrisk.monteCarloSimulation(altResult, stressDist, ...
                    'NumSimulations', nSim, 'MissionTime', mt, 'Shape', sh, ...
                    'Seed', 42, 'BootstrapCI', 0.90);
                txt = sprintf(['Monte Carlo Simulation\n' ...
                    '─────────────────────────\n' ...
                    'Simulations: %d\n' ...
                    'Mean F(t):   %.8f\n' ...
                    'Median F(t): %.8f\n' ...
                    '90%% CI:      [%.8f, %.8f]\n' ...
                    'PPM Mean:    %.1f\n' ...
                    'PPM Range:   [%.1f, %.1f]'], ...
                    result.numSimulations, result.meanFailureProbability, ...
                    result.medianFailureProbability, result.ciLower, result.ciUpper, ...
                    result.ppmMean, result.ppmBounds(1), result.ppmBounds(2));
                obj.FR_ResultArea.Value = txt;

                % Histogram
                cla(obj.FR_Axes);
                histogram(obj.FR_Axes, result.failureProbabilities, 50, 'FaceColor', [0.3 0.5 0.8]);
                xlabel(obj.FR_Axes, 'Failure Probability');
                ylabel(obj.FR_Axes, 'Count');
                title(obj.FR_Axes, 'Monte Carlo Distribution');
                xline(obj.FR_Axes, result.meanFailureProbability, 'r-', 'LineWidth', 2);
            catch ex
                obj.FR_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onFRSensitivity(obj, ~)
            try
                altResult = obj.getOrBuildAltResult();
                stressDist = obj.parseStressDist();
                mt = obj.FR_MissionTime.Value;
                sh = obj.FR_Shape.Value;
                result = reliability.fieldrisk.sensitivityAnalysis(altResult, stressDist, ...
                    'MissionTime', mt, 'Shape', sh);
                lines = {'Sensitivity Analysis'; '─────────────────────────────────────────'};
                lines{end+1} = sprintf('Baseline Risk: %.8f', result.baselineRisk);
                lines{end+1} = '';
                lines{end+1} = sprintf('%-15s %12s %12s', 'Parameter', '% Change', 'Elasticity');
                for i = 1:numel(result.ranking)
                    idx = find(strcmp({result.sensitivities.name}, result.ranking{i}));
                    if ~isempty(idx)
                        lines{end+1} = sprintf('%-15s %12.2f %12.2f', ...
                            result.sensitivities(idx).name, ...
                            result.sensitivities(idx).percentChange, ...
                            result.sensitivities(idx).elasticity); %#ok<AGROW>
                    end
                end
                obj.FR_ResultArea.Value = strjoin(lines, newline);

                % Tornado chart
                cla(obj.FR_Axes);
                if isfield(result, 'tornadoData') && ~isempty(result.tornadoData)
                    nP = min(size(result.tornadoData, 1), numel(result.ranking));
                    names = result.ranking(1:nP);
                    low = result.tornadoData(1:nP, 1);
                    high = result.tornadoData(1:nP, 2);
                    base = result.baselineRisk;
                    barh(obj.FR_Axes, 1:nP, high - low);
                    set(obj.FR_Axes, 'YTick', 1:nP, 'YTickLabel', names);
                    xlabel(obj.FR_Axes, 'Risk Range');
                    title(obj.FR_Axes, 'Sensitivity Tornado Chart');
                end
            catch ex
                obj.FR_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

        function onFRProjection(obj, ~)
            try
                altResult = obj.getOrBuildAltResult();
                stressDist = obj.parseStressDist();
                useTemp = stressDist.values(1);  % use lowest stress as reference
                sh = obj.FR_Shape.Value;
                proj = reliability.fieldrisk.useConditionProjection(altResult, useTemp, 'Shape', sh);
                txt = sprintf(['Use Condition Projection (T=%d°C)\n' ...
                    '─────────────────────────\n' ...
                    'Char. Life:    %.1f\n' ...
                    'B1 Life:       %.1f\n' ...
                    'B10 Life:      %.1f\n' ...
                    'Median Life:   %.1f\n' ...
                    'MTTF:          %.1f'], ...
                    useTemp, proj.characteristicLife, proj.B1Life, proj.B10Life, ...
                    proj.medianLife, proj.MTTF);
                obj.FR_ResultArea.Value = txt;

                % Reliability curve
                cla(obj.FR_Axes);
                plot(obj.FR_Axes, proj.timePoints, proj.reliability, 'b-', 'LineWidth', 2);
                xlabel(obj.FR_Axes, 'Time');
                ylabel(obj.FR_Axes, 'Reliability R(t)');
                title(obj.FR_Axes, sprintf('Reliability at %d°C', useTemp));
                grid(obj.FR_Axes, 'on');
            catch ex
                obj.FR_ResultArea.Value = sprintf('Error: %s', ex.message);
            end
        end

    end
end
