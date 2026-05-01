classdef test_field_failure_probability < matlab.unittest.TestCase
    methods (Test)
        function testDiscreteStress(testCase)
            % Create a mock ALT result
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.6, 0.8];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            
            stressDist = struct('type', 'discrete', ...
                'values', [25, 55], ...
                'probabilities', [0.7, 0.3]);
            
            result = reliability.fieldrisk.fieldFailureProbability(mockResult, stressDist, ...
                'MissionTime', 50000, 'Shape', 2);
            
            testCase.verifyGreaterThanOrEqual(result.failureProbability, 0);
            testCase.verifyLessThanOrEqual(result.failureProbability, 1);
            testCase.verifyEqual(result.reliability, 1 - result.failureProbability, 'AbsTol', 1e-12);
        end
        function testHigherStressMeansHigherRisk(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.6, 0.8];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            
            stressLow = struct('type', 'discrete', 'values', 25, 'probabilities', 1);
            stressHigh = struct('type', 'discrete', 'values', 85, 'probabilities', 1);
            
            % Use short mission time so neither saturates to 1
            resultLow = reliability.fieldrisk.fieldFailureProbability(mockResult, stressLow, ...
                'MissionTime', 10, 'Shape', 2);
            resultHigh = reliability.fieldrisk.fieldFailureProbability(mockResult, stressHigh, ...
                'MissionTime', 10, 'Shape', 2);
            
            testCase.verifyGreaterThan(resultHigh.failureProbability, resultLow.failureProbability);
        end
        function testPPMCalculation(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.6, 0.8];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            
            stressDist = struct('type', 'discrete', 'values', 25, 'probabilities', 1);
            result = reliability.fieldrisk.fieldFailureProbability(mockResult, stressDist, ...
                'MissionTime', 50000, 'Shape', 2);
            
            testCase.verifyEqual(result.ppm, result.failureProbability * 1e6, 'RelTol', 1e-6);
        end
    end
end
