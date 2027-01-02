classdef tWorkspace < matlab.unittest.TestCase
    %tWorkspace Tests for docmaker.Workspace.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )

        function tSavesAndLoadsQuotedPath( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            f = fullfile( fixture.Folder, "Publisher's sample.mat" );
            targetFile = fullfile( fixture.Folder, "Loaded variables.mat" );
            source = docmaker.Workspace( "save", 0, "load", 0, ...
                "first", 42, "second", 17 );
            target = docmaker.Workspace( "save", 0, "load", 0 );

            source.save( f, "first" )
            source.save( f, "second", "-append" )
            target.load( f, "second" )

            % Read back the target through a MAT-file for R2021a compatibility.
            target.save( targetFile )
            testCase.verifyEqual( load( f ), struct( "first", 42, "second", 17 ) )
            testCase.verifyEqual( load( targetFile ), ...
                struct( "save", 0, "load", 0, "second", 17 ) )
        end % tSavesAndLoadsQuotedPath

        function tEvaluationRejectsValueOutputsBeforeR2022a( testCase )
            testCase.assumeTrue( isMATLABReleaseOlderThan( "R2022a" ) )
            import matlab.unittest.constraints.Throws

            workspace = docmaker.Workspace();
            workspace.evalin( "second = 17;" )

            testCase.verifyEqual( strtrim( workspace.evalinc( "disp(second)" ) ), "17" )
            testCase.verifyThat( @() workspace.evalin( "second" ), ...
                Throws( "docmaker:OperationFailed", "WhenNargoutIs", 1 ) )
            testCase.verifyThat( @() workspace.evalinc( "second" ), ...
                Throws( "docmaker:OperationFailed", "WhenNargoutIs", 2 ) )
        end % tEvaluationRejectsValueOutputsBeforeR2022a

        function tEvaluationReturnsValuesOnSupportedReleases( testCase )
            testCase.assumeFalse( isMATLABReleaseOlderThan( "R2022a" ) )

            workspace = docmaker.Workspace();
            workspace.evalin( "second = 17;" )

            [~, value] = workspace.evalinc( "second" );
            testCase.verifyEqual( workspace.evalin( "second" ), 17 )
            testCase.verifyEqual( value, 17 )
        end % tEvaluationReturnsValuesOnSupportedReleases

    end % methods ( Test )

end % classdef
