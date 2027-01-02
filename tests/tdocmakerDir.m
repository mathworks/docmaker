classdef tdocmakerDir < matlab.unittest.TestCase
    %tdocmakerDir Tests for docmaker.dir.
    %
    %   Copyright 2026-2027 The MathWorks, Inc.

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
            testCase.verifyError( ...
                @() docmaker.dir( existing, absent, OutputType="struct" ), ...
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
            testCase.verifyEqual( t.verified, true )
            testCase.verifyEqual( t.folder, folder )
            testCase.verifyEqual( t.name, "Guide" )
            testCase.verifyEqual( t.extension, ".MD" )

            s = docmaker.dir( alias, md, OutputType="struct" );
            testCase.verifyEqual( s, dir( md ) )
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

        function tWildcardKeepsStoredExtension( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            folder = string( fixture.Folder );
            file = fullfile( folder, "Guide.MD" );
            copyfile( which( "docmaker.dir" ), file )
            query = fullfile( folder, "*.md" );
            testCase.assumeTrue( ~isempty( dir( query ) ), ...
                "The filesystem must match the lowercase extension." )

            t = docmaker.dir( query );
            testCase.verifyEqual( t.file, file )
            testCase.verifyEqual( t.extension, ".MD" )
        end % tWildcardKeepsStoredExtension

        function tLinkedFolderKeepsHierarchy( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            root = string( fixture.Folder );
            target = fullfile( root, "Targets", "Manual" );
            mkdir( target )
            copyfile( which( "docmaker.dir" ), fullfile( target, "Guide.md" ) )
            links = fullfile( root, "Docs" );
            mkdir( links )
            link = fullfile( links, "Linked" );
            createFolderLink( testCase, link, target )

            t = docmaker.dir( fullfile( link, "*.md" ) );
            testCase.verifyEqual( t.file, fullfile( link, "Guide.md" ) )
            testCase.verifyEqual( t.verified, true )
            testCase.verifyEqual( docmaker.superfolder( links, t.folder ), links )
            testCase.verifyEqual( docmaker.dirutils( "path", link ), link )
        end % tLinkedFolderKeepsHierarchy

        function tPosixParentThroughLink( testCase )
            testCase.assumeTrue( isunix(), "POSIX resolves .. after following a link." )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            root = string( fixture.Folder );
            targets = fullfile( root, "Targets" );
            target = fullfile( targets, "Manual" );
            mkdir( target )
            copyfile( which( "docmaker.dir" ), fullfile( targets, "Marker.txt" ) )
            link = fullfile( root, "Linked" );
            createFolderLink( testCase, link, target )

            parent = docmaker.dirutils( "path", link + "/.." );
            testCase.verifyTrue( endsWith( parent, "/Targets" ) )
            testCase.verifyTrue( isfile( fullfile( parent, "Marker.txt" ) ) )
        end % tPosixParentThroughLink

        function tAbspathPreservesShape( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            root = string( fixture.Folder );
            folder = fullfile( root, "Folder" );
            mkdir( folder )
            file = fullfile( folder, "Guide.md" );
            copyfile( which( "docmaker.dir" ), file )
            entries = [root, folder; file, root];

            [paths, ok] = docmaker.abspath( entries );
            testCase.verifyEqual( paths, entries )
            testCase.verifyEqual( ok, true(4,1) )
            testCase.verifyEqual( docmaker.abspath( entries ), entries )
        end % tAbspathPreservesShape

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
                true(3,1), 'VariableNames', ["file", "folder", "name", ...
                "extension", "date", "bytes", "isdir", "verified"] );

            tActual = docmaker.dir( [first, query], third );

            testCase.verifyEqual( tActual, tExpected )
            testCase.verifyEqual( ...
                docmaker.dir( [first, query], third, OutputType="table" ), tActual )
            testCase.verifyEqual( ...
                docmaker.dir( [first, query], third, OutputType="struct" ), s )
        end % tTableColumnsFollowListing

        function tEmptyResults( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            query = fullfile( fixture.Folder, "*.md" );
            tExpected = table( 'Size', [0 8], 'VariableTypes', ...
                ["string", "string", "string", "string", ...
                "string", "double", "logical", "logical"], 'VariableNames', ...
                ["file", "folder", "name", "extension", "date", "bytes", ...
                "isdir", "verified"] );

            testCase.verifyEqual( docmaker.dir(), tExpected )
            testCase.verifyEqual( docmaker.dir( strings( 1, 0 ) ), tExpected )
            testCase.verifyEqual( docmaker.dir( query ), tExpected )
            testCase.verifyEqual( docmaker.dir( OutputType="struct" ), dir( query ) )
            testCase.verifyEqual( ...
                docmaker.dir( query, OutputType="struct" ), dir( query ) )
        end % tEmptyResults

        function tRejectsInvalidOutputType( testCase )
            testCase.verifyError( @() docmaker.dir( OutputType="cell" ), ...
                "MATLAB:validators:mustBeMember" )
        end % tRejectsInvalidOutputType

        function tOptionNameAsQuery( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            testCase.applyFixture( ...
                matlab.unittest.fixtures.CurrentFolderFixture( fixture.Folder ) );
            copyfile( which( "docmaker.dir" ), "OutputType" )
            copyfile( which( "docmaker.dir" ), "struct" )

            t = docmaker.dir( "OutputType" );
            both = docmaker.dir( ["OutputType", "struct"] );
            s = docmaker.dir( "./OutputType", OutputType="struct" );

            testCase.verifyEqual( t.name, "OutputType" )
            testCase.verifyEqual( both.name, ["OutputType"; "struct"] )
            testCase.verifyEqual( s, dir( "OutputType" ) )
        end % tOptionNameAsQuery
    end % methods

end % classdef

function createFolderLink( testCase, link, target )
%createFolderLink  Create a link and unlink it before cleaning the fixture.

if ispc
    command = sprintf( 'cmd.exe /d /c mklink /J "%s" "%s"', link, target );
    remove = sprintf( 'cmd.exe /d /c rmdir "%s"', link );
else
    quote = @(p) "'" + replace( p, "'", "'\''" ) + "'";
    command = "ln -s " + quote( target ) + " " + quote( link );
    remove = "unlink " + quote( link );
end
[status, message] = system( command );
testCase.assertEqual( status, 0, message )
testCase.addTeardown( @() testCase.verifyEqual( system( remove ), 0 ) )

end % createFolderLink
