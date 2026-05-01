classdef test_monte_carlo_simulation < matlab.unittest.TestCase
    methods (Test)
        function testBasicMC(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.65, 0.75];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            
            stressDist = struct('type', 'discrete', 'values', [25, 55], ...
                'probabilities', [0.7, 0.3]);
            
            result = reliability.fieldrisk.monteCarloSimulation(mockResult, stressDist, ...
                'NumSimulations', 1000, 'MissionTime', 50000, 'Shape', 2, 'Seed', 42);
            
            testCase.verifyGreaterThan(result.meanFailureProbability, 0);
            testCase.verifyEqual(result.numSimulations, 1000);
            testCase.verifyLessThan(result.ciLower, result.ciUpper);
        end
        function testCIContainsMean(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.65, 0.75];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            
            % Use short mission time so failure prob does not saturate to 1
            stressDist = struct('type', 'discrete', 'values', 25, 'probabilities', 1);
            
            result = reliability.fieldrisk.monteCarloSimulation(mockResult, stressDist, ...
                'NumSimulations', 2000, 'MissionTime', 10, 'Shape', 2, 'Seed', 99);
            
            testCase.verifyGreaterThanOrEqual(result.meanFailureProbability, result.ciLower);
            testCase.verifyLessThanOrEqual(result.meanFailureProbability, result.ciUpper);
        end
        function testReproducibility(testCase)
            kB = 8.617e-5; Ea = 0.7;
            A = 1e-8;
            mockResult = struct();
            mockResult.activationEnergy = Ea;
            mockResult.eaBounds = [0.65, 0.75];
            mockResult.preExponential = A;
            mockResult.model = @(T) A * exp(Ea/(kB*(T+273.15)));
            
            stressDist = struct('type', 'discrete', 'values', 30, 'probabilities', 1);
            
            r1 = reliability.fieldrisk.monteCarloSimulation(mockResult, stressDist, ...
                'NumSimulations', 500, 'MissionTime', 50000, 'Shape', 2, 'Seed', 123);
            r2 = reliability.fieldrisk.monteCarloSimulation(mockResult, stressDist, ...
                'NumSimulations', 500, 'MissionTime', 50000, 'Shape', 2, 'Seed', 123);
            
            testCase.verifyEqual(r1.meanFailureProbability, r2.meanFailureProbability, 'AbsTol', 1e-12);
        end
    end
end
