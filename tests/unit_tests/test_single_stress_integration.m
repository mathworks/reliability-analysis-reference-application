classdef test_single_stress_integration < matlab.unittest.TestCase
    methods (Test)
        function testSingleStress(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.65, 0.75];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            
            result = reliability.fieldrisk.singleStressIntegration(mockResult, 40, 50000, 'Shape', 2);
            
            testCase.verifyGreaterThanOrEqual(result.failureProbability, 0);
            testCase.verifyLessThanOrEqual(result.failureProbability, 1);
            testCase.verifyEqual(result.reliability, 1 - result.failureProbability, 'AbsTol', 1e-12);
        end
        function testHigherTempHigherFailure(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.65, 0.75];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            
            % Use short mission time so neither saturates to 1
            r1 = reliability.fieldrisk.singleStressIntegration(mockResult, 25, 10, 'Shape', 2);
            r2 = reliability.fieldrisk.singleStressIntegration(mockResult, 85, 10, 'Shape', 2);
            
            testCase.verifyGreaterThan(r2.failureProbability, r1.failureProbability);
        end
        function testPPM(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.65, 0.75];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            
            result = reliability.fieldrisk.singleStressIntegration(mockResult, 40, 50000, 'Shape', 2);
            testCase.verifyEqual(result.ppm, result.failureProbability * 1e6, 'RelTol', 1e-6);
        end
    end
end
