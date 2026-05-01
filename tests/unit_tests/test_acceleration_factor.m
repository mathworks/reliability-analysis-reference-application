classdef test_acceleration_factor < matlab.unittest.TestCase
    methods (Test)
        function testArrheniusAF(testCase)
            % Known AF: Ea=0.7, T_use=55°C, T_test=125°C
            kB = 8.617e-5;
            Ea = 0.7;
            T_use = 55 + 273.15;
            T_test = 125 + 273.15;
            expectedAF = exp((Ea/kB) * (1/T_use - 1/T_test));
            
            result = reliability.acceleration.accelerationFactor('arrhenius', 55, 125, 'Ea', 0.7);
            testCase.verifyEqual(result.AF, expectedAF, 'RelTol', 1e-6);
        end
        function testCoffinMansonAF(testCase)
            % Known AF: m=2.5, deltaT_test=100, deltaT_use=30
            expectedAF = (100/30)^2.5;
            result = reliability.acceleration.accelerationFactor('coffinManson', 30, 100, 'Exponent', 2.5);
            testCase.verifyEqual(result.AF, expectedAF, 'RelTol', 1e-6);
        end
        function testAFGreaterThanOne(testCase)
            % Harsher test conditions should give AF > 1
            result = reliability.acceleration.accelerationFactor('arrhenius', 25, 125, 'Ea', 0.7);
            testCase.verifyGreaterThan(result.AF, 1);
        end
        function testAFIdenticalStress(testCase)
            % Same stress -> AF = 1
            result = reliability.acceleration.accelerationFactor('arrhenius', 85, 85, 'Ea', 0.7);
            testCase.verifyEqual(result.AF, 1.0, 'AbsTol', 1e-10);
        end
        function testAFFromFittedModel(testCase)
            % Create a mock arrhenius result struct
            kB = 8.617e-5;
            mockResult = struct();
            mockResult.activationEnergy = 0.7;
            mockResult.eaBounds = [0.6, 0.8];
            mockResult.preExponential = 1e-8;
            mockResult.model = @(T) 1e-8 * exp(0.7/(kB*(T+273.15)));
            
            result = reliability.acceleration.accelerationFactor(mockResult, 55, 125);
            testCase.verifyGreaterThan(result.AF, 1);
        end
    end
end
