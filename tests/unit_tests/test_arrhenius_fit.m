classdef test_arrhenius_fit < matlab.unittest.TestCase
    methods (Test)
        function testBasicArrheniusFit(testCase)
            % Known Arrhenius model: Ea=0.7 eV
            % At 3 temperatures, generate Weibull data with known scale
            kB = 8.617e-5;
            Ea = 0.7;
            A = 1e-8;
            temps = [85, 105, 125]; % Celsius
            beta = 2.0;
            rng(100);
            
            allTimes = [];
            allCensored = [];
            allStress = [];
            for i = 1:3
                T_K = temps(i) + 273.15;
                eta = A * exp(Ea / (kB * T_K));
                t = wblrnd(eta, beta, 20, 1);
                allTimes = [allTimes; t];
                allCensored = [allCensored; false(20, 1)];
                allStress = [allStress; repmat(temps(i), 20, 1)];
            end
            
            data = reliability.utils.ReliabilityData(allTimes, allCensored, ...
                'StressLevel', allStress, 'StressType', 'Temperature_C');
            result = reliability.acceleration.arrhenius(data);
            
            testCase.verifyEqual(result.activationEnergy, Ea, 'RelTol', 0.20);
            testCase.verifyGreaterThan(result.rSquared, 0.90);
        end
        function testModelPrediction(testCase)
            % Verify the model function handle works
            kB = 8.617e-5; Ea = 0.7; A = 1e-8;
            temps = [85, 105, 125];
            beta = 2.0;
            rng(101);
            allTimes = []; allCensored = []; allStress = [];
            for i = 1:3
                T_K = temps(i) + 273.15;
                eta = A * exp(Ea / (kB * T_K));
                t = wblrnd(eta, beta, 20, 1);
                allTimes = [allTimes; t]; allCensored = [allCensored; false(20,1)];
                allStress = [allStress; repmat(temps(i),20,1)];
            end
            data = reliability.utils.ReliabilityData(allTimes, allCensored, ...
                'StressLevel', allStress);
            result = reliability.acceleration.arrhenius(data);
            
            % Model should return positive life at any temperature
            life25 = result.model(25);
            testCase.verifyGreaterThan(life25, 0);
            % Life at lower temp should be longer
            life85 = result.model(85);
            testCase.verifyGreaterThan(life25, life85);
        end
        function testOutputFields(testCase)
            rng(102);
            temps = [100, 125, 150];
            allTimes = []; allCensored = []; allStress = [];
            for i = 1:3
                t = wblrnd(1000/(i*2), 2, 15, 1);
                allTimes = [allTimes; t]; allCensored = [allCensored; false(15,1)];
                allStress = [allStress; repmat(temps(i),15,1)];
            end
            data = reliability.utils.ReliabilityData(allTimes, allCensored, 'StressLevel', allStress);
            result = reliability.acceleration.arrhenius(data);
            
            testCase.verifyTrue(isfield(result, 'activationEnergy'));
            testCase.verifyTrue(isfield(result, 'preExponential'));
            testCase.verifyTrue(isfield(result, 'rSquared'));
            testCase.verifyTrue(isfield(result, 'model'));
            testCase.verifyTrue(isa(result.model, 'function_handle'));
        end
    end
end
