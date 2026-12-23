classdef tsuperfolder < matlab.unittest.TestCase
    %tsuperfolder Tests for docmaker.superfolder.
    %
    %   Copyright 2026 The MathWorks, Inc.

    properties ( Access = private )
        Root (1,1) string
        Branches (1,2) string
    end

    methods ( TestClassSetup )
        function selectRootAndBranches( testCase )
            if ispc
                testCase.Root = string( getenv( "SystemDrive" ) ) + filesep;
                testCase.Branches = [string( getenv( "SystemRoot" ) ), ...
                    fullfile( testCase.Root, "Program Files" )];
            else
                testCase.Root = "/";
                testCase.Branches = ["/usr", "/tmp"];
            end
            testCase.assumeTrue( all( isfolder( testCase.Branches ) ), ...
                "The test requires two existing folders under the root." )
        end % selectRootAndBranches
    end

    methods ( Test )
        function tExplicitRootAndDescendant( testCase )
            [ok, attributes] = fileattrib( testCase.Root );
            testCase.assertTrue( ok )
            root = string( attributes.Name );

            ancestor = docmaker.superfolder( root, testCase.Branches(1) );

            testCase.verifyEqual( ancestor, root )
        end % tExplicitRootAndDescendant

        function tOnlyCommonAncestorIsRoot( testCase )
            ancestor = docmaker.superfolder( ...
                testCase.Branches(1), testCase.Branches(2) );

            testCase.verifyEqual( ancestor, testCase.Root )
        end % tOnlyCommonAncestorIsRoot
    end

end % classdef
