classdef test_use_condition_projection < matlab.unittest.TestCase
    methods (Test)
        function testProjection(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.65, 0.75];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            mockResult.temperatures = [85, 105, 125];
            
            result = reliability.fieldrisk.useConditionProjection(mockResult, 40, 'Shape', 2);
            
            testCase.verifyGreaterThan(result.characteristicLife, 0);
            testCase.verifyGreaterThan(result.medianLife, 0);
            testCase.verifyGreaterThan(result.B10Life, 0);
            testCase.verifyGreaterThan(result.B1Life, 0);
            testCase.verifyGreaterThan(result.MTTF, 0);
        end
        function testBxLifeOrdering(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.65, 0.75];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            mockResult.temperatures = [85, 105, 125];
            
            result = reliability.fieldrisk.useConditionProjection(mockResult, 40, 'Shape', 2);
            
            % B1 < B10 < median < characteristic life (for beta > 1)
            testCase.verifyLessThan(result.B1Life, result.B10Life);
            testCase.verifyLessThan(result.B10Life, result.medianLife);
            testCase.verifyLessThan(result.medianLife, result.characteristicLife);
        end
        function testReliabilityCurve(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.65, 0.75];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            mockResult.temperatures = [85, 105, 125];
            
            result = reliability.fieldrisk.useConditionProjection(mockResult, 40, 'Shape', 2);
            
            % Reliability should be monotonically decreasing
            testCase.verifyTrue(all(diff(result.reliability) <= 0));
            % CDF should be monotonically increasing
            testCase.verifyTrue(all(diff(result.cdf) >= 0));
            % R(0) should be ~1, R(inf) should approach 0
            testCase.verifyEqual(result.reliability(1), 1, 'AbsTol', 0.01);
        end
    end
end
