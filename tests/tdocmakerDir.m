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

            actual = docmaker.dir( first, unmatched, matching );

            testCase.verifyEqual( actual.path, ...
                [first; fullfile( subfolder, "a.m" )] )
        end % tRecursivePatternsKeepFirstOccurrence

        function tTableColumnsFollowListing( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            root = string( fixture.Folder );
            first = fullfile( root, "z.archive.md" );
            second = fullfile( root, "a.md" );
            third = fullfile( root, "README" );
            copyfile( which( "docmaker.dir" ), first )
            copyfile( first, third )
            mkdir( second )
            query = fullfile( root, "*.md" );
            listing = [dir( query ); dir( third )];
            [~, order] = ismember( ["z.archive.md"; "a.md"; "README"], ...
                string( {listing.name} ) );
            listing = listing(order);
            expected = table( [first; second; third], repmat( root, 3, 1 ), ...
                ["z.archive"; "a"; "README"], [".md"; ".md"; ""], ...
                string( {listing.date}.' ), [listing.bytes].', [false; true; false], ...
                'VariableNames', ...
                ["path", "folder", "name", "extension", "date", "bytes", "isdir"] );

            actual = docmaker.dir( [first, query], third );

            testCase.verifyEqual( actual, expected )
        end % tTableColumnsFollowListing

        function tEmptyResults( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            query = fullfile( fixture.Folder, "*.md" );
            expected = table( 'Size', [0 7], 'VariableTypes', ...
                ["string", "string", "string", "string", ...
                "string", "double", "logical"], 'VariableNames', ...
                ["path", "folder", "name", "extension", "date", "bytes", "isdir"] );

            testCase.verifyEqual( docmaker.dir(), expected )
            testCase.verifyEqual( docmaker.dir( strings( 1, 0 ) ), expected )
            testCase.verifyEqual( docmaker.dir( query ), expected )
        end % tEmptyResults
    end % methods

end % classdef
