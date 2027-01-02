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

    end % methods ( Test )

end % classdef
