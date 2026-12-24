classdef tdocmakerDir < matlab.unittest.TestCase
    %tdocmakerDir Tests for docmaker.dir.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )
        function tMissingLiteralWithValidPath( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            existing = string( which( "docmaker.dir" ) );
            absent = fullfile( string( fixture.Folder ), "missing.m" );

            testCase.verifyError( @() docmaker.dir( [existing, absent] ), ...
                "docmaker:NotFound" )
            testCase.verifyError( @() docmaker.dir( existing, absent ), ...
                "docmaker:NotFound" )
        end % tMissingLiteralWithValidPath

        function tRejectsMissingStringBeforeLookup( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            absent = fullfile( string( fixture.Folder ), "missing.m" );
            missingPath = string( missing );

            testCase.verifyError( @() docmaker.dir( [absent, missingPath] ), ...
                "MATLAB:validators:mustBeNonmissing" )
            testCase.verifyError( @() docmaker.dir( absent, missingPath ), ...
                "MATLAB:validators:mustBeNonmissing" )
        end % tRejectsMissingStringBeforeLookup

        function tRecursivePatternsKeepFirstOccurrence( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            root = string( fixture.Folder );
            subfolder = fullfile( root, "subfolder" );
            mkdir( subfolder )
            first = fullfile( subfolder, "z.m" );
            source = which( "docmaker.dir" );
            copyfile( source, first )
            copyfile( source, fullfile( subfolder, "a.m" ) )
            matching = fullfile( root, "**", "*.m" );
            unmatched = fullfile( root, "**", "*.md" );

            s = docmaker.dir( first, unmatched, matching );

            testCase.verifyEqual( string( {s.name} ), ["z.m", "a.m"] )
            testCase.verifyEqual( docmaker.dir( unmatched ), dir( '' ) )
        end % tRecursivePatternsKeepFirstOccurrence

        function tEmptyInputs( testCase )
            expected = dir( '' );

            testCase.verifyEqual( docmaker.dir(), expected )
            testCase.verifyEqual( docmaker.dir( strings( 1, 0 ) ), expected )
        end % tEmptyInputs
    end % methods

end % classdef
