classdef test_fisher_exact < matlab.unittest.TestCase
    methods (Test)
        function testKnownSignificant(testCase)
            % Strong association
            table = [8 1; 1 8];
            result = reliability.stats.fisherExactTest(table);
            testCase.verifyLessThan(result.pValue, 0.05);
            testCase.verifyGreaterThan(result.oddsRatio, 1);
        end
        function testKnownNonSignificant(testCase)
            % No association
            table = [5 5; 5 5];
            result = reliability.stats.fisherExactTest(table);
            testCase.verifyGreaterThan(result.pValue, 0.05);
            testCase.verifyEqual(result.oddsRatio, 1, 'AbsTol', 1e-10);
        end
        function testSymmetricTable(testCase)
            table = [10 10; 10 10];
            result = reliability.stats.fisherExactTest(table);
            testCase.verifyEqual(result.oddsRatio, 1, 'AbsTol', 1e-10);
            testCase.verifyGreaterThanOrEqual(result.pValue, 0.99);
        end
        function testPerfectAssociation(testCase)
            table = [10 0; 0 10];
            result = reliability.stats.fisherExactTest(table);
            testCase.verifyLessThan(result.pValue, 0.001);
            testCase.verifyEqual(result.oddsRatio, Inf);
        end
        function testSingleCell(testCase)
            % Edge case: zero in one cell
            table = [5 0; 3 7];
            result = reliability.stats.fisherExactTest(table);
            testCase.verifyLessThan(result.pValue, 1);
            testCase.verifyGreaterThanOrEqual(result.pValue, 0);
        end
        function testPValueRange(testCase)
            table = [3 4; 5 2];
            result = reliability.stats.fisherExactTest(table);
            testCase.verifyGreaterThanOrEqual(result.pValue, 0);
            testCase.verifyLessThanOrEqual(result.pValue, 1);
        end
    end
end
