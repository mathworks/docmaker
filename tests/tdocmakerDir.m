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

            tActual = docmaker.dir( first, unmatched, matching );

            testCase.verifyEqual( tActual.file, ...
                [first; fullfile( subfolder, "a.m" )] )
        end % tRecursivePatternsKeepFirstOccurrence

        function tDeduplicatesAliasesUsingStoredCase( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            root = string( fixture.Folder );
            folder = fullfile( root, "MixedCase" );
            mkdir( folder )
            md = fullfile( folder, "Guide.MD" );
            copyfile( which( "docmaker.dir" ), md )
            alias = fullfile( root, "mixedcase", "guide.md" );
            testCase.assumeTrue( isfile( alias ), ...
                "The test directory must accept alternate case." )

            t = docmaker.dir( alias, md, fullfile( folder, "*.MD" ) );

            testCase.verifyEqual( t.file, md )
            testCase.verifyEqual( t.folder, folder )
            testCase.verifyEqual( t.name, "Guide" )
            testCase.verifyEqual( t.extension, ".MD" )
        end % tDeduplicatesAliasesUsingStoredCase

        function tParentWildcardResolvesLiteralName( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            root = string( fixture.Folder );
            folder = fullfile( root, "MixedCase" );
            mkdir( folder )
            md = fullfile( folder, "Guide.MD" );
            copyfile( which( "docmaker.dir" ), md )
            literal = fullfile( root, "**", "guide.md" );
            wildcard = fullfile( root, "**", "*.md" );
            testCase.assumeTrue( ~isempty( dir( literal ) ) && ...
                ~isempty( dir( wildcard ) ), "Both selectors must match." )

            t = docmaker.dir( literal );
            forward = docmaker.dir( literal, wildcard );
            reverse = docmaker.dir( wildcard, literal );

            testCase.verifyEqual( t.file, md )
            testCase.verifyEqual( forward.file, md )
            testCase.verifyEqual( reverse.file, md )
        end % tParentWildcardResolvesLiteralName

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
            s = [dir( query ); dir( third )];
            [~, order] = ismember( ["z.archive.md"; "a.md"; "README"], ...
                string( {s.name} ) );
            s = s(order);
            tExpected = table( [first; second; third], repmat( root, 3, 1 ), ...
                ["z.archive"; "a"; "README"], [".md"; ".md"; ""], ...
                string( {s.date}.' ), [s.bytes].', [false; true; false], ...
                'VariableNames', ...
                ["file", "folder", "name", "extension", "date", "bytes", "isdir"] );

            tActual = docmaker.dir( [first, query], third );

            testCase.verifyEqual( tActual, tExpected )
        end % tTableColumnsFollowListing

        function tEmptyResults( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            query = fullfile( fixture.Folder, "*.md" );
            tExpected = table( 'Size', [0 7], 'VariableTypes', ...
                ["string", "string", "string", "string", ...
                "string", "double", "logical"], 'VariableNames', ...
                ["file", "folder", "name", "extension", "date", "bytes", "isdir"] );

            testCase.verifyEqual( docmaker.dir(), tExpected )
            testCase.verifyEqual( docmaker.dir( strings( 1, 0 ) ), tExpected )
            testCase.verifyEqual( docmaker.dir( query ), tExpected )
        end % tEmptyResults
    end % methods

end % classdef
