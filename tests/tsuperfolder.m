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
            root = testCase.Root;

            ancestor = docmaker.superfolder( root, testCase.Branches(1) );

            testCase.verifyEqual( ancestor, root )
        end % tExplicitRootAndDescendant

        function tRelativeRootWithDotComponents( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            testCase.applyFixture( ...
                matlab.unittest.fixtures.CurrentFolderFixture( fixture.Folder ) );
            mkdir( "child" )

            ancestor = docmaker.superfolder( ".", fullfile( "child", "..", "child" ) );
            testCase.verifyEqual( ancestor, string( fixture.Folder ) )
        end % tRelativeRootWithDotComponents

        function tOnlyCommonAncestorIsRoot( testCase )
            ancestor = docmaker.superfolder( ...
                testCase.Branches(1), testCase.Branches(2) );

            testCase.verifyEqual( ancestor, testCase.Root )
        end % tOnlyCommonAncestorIsRoot
    end

end % classdef
