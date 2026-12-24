classdef tdocmakerDir < matlab.unittest.TestCase
    %tdocmakerDir Tests for docmaker.dir.
    %
    %   Copyright 2026 The MathWorks, Inc.

    properties ( TestParameter )
        numberOfOutputs = num2cell( 1:6 )
    end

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

        function tPathOutputsFollowListing( testCase, numberOfOutputs )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            root = string( fixture.Folder );
            first = fullfile( root, "z.md" );
            second = fullfile( root, "a.md" );
            copyfile( which( "docmaker.dir" ), first )
            mkdir( second )
            query = fullfile( root, "*.md" );
            listing = dir( query );
            [~, order] = ismember( ["z.md"; "a.md"], string( {listing.name} ) );
            expected = {listing(order), [first; second], [root; root], ...
                ["z"; "a"], [".md"; ".md"], [false; true]};
            actual = cell( 1, numberOfOutputs );

            [actual{:}] = docmaker.dir( first, query );

            testCase.verifyEqual( actual, expected(1:numberOfOutputs) )
        end % tPathOutputsFollowListing

        function tUnmatchedPathOutputs( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            query = fullfile( fixture.Folder, "*.md" );

            [s, f, p, n, e, x] = docmaker.dir( query );

            emptyText = strings( 0, 1 );
            testCase.verifyEqual( {s, f, p, n, e, x}, ...
                {dir( '' ), emptyText, emptyText, emptyText, emptyText, false( 0, 1 )} )
        end % tUnmatchedPathOutputs

        function tEmptyInputs( testCase )
            expected = dir( '' );

            testCase.verifyEqual( docmaker.dir(), expected )
            testCase.verifyEqual( docmaker.dir( strings( 1, 0 ) ), expected )
        end % tEmptyInputs
    end % methods

end % classdef
