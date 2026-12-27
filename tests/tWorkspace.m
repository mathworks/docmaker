classdef tWorkspace < matlab.unittest.TestCase
    %tWorkspace Tests for docmaker.Workspace.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )

        function tSavesAndLoadsQuotedPath( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            f = fullfile( fixture.Folder, "Publisher's sample.mat" );
            source = docmaker.Workspace( "save", 0, "load", 0, ...
                "first", 42, "second", 17 );
            target = docmaker.Workspace( "save", 0, "load", 0 );

            source.save( f, "first" )
            source.save( f, "second", "-append" )
            target.load( f, "second" )

            testCase.verifyEqual( load( f ), struct( "first", 42, "second", 17 ) )
            testCase.verifyEqual( target.evalin( "second" ), 17 )
            testCase.verifyEqual( target.evalin( "exist('first','var')" ), 0 )
        end % tSavesAndLoadsQuotedPath

    end % methods ( Test )

end % classdef
