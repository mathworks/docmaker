classdef tfspath < matlab.unittest.TestCase
    %tfspath Tests for docmaker.fspath.
    %
    %   Copyright 2026 The MathWorks, Inc.

    properties ( Access = private )
        Folder (1,1) string
    end

    methods ( TestMethodSetup )
        function createFolder( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            testCase.Folder = string( fixture.Folder );
        end
    end % methods

    methods ( Test )
        function tResolvesOrdinaryAlias( testCase )
            folder = fullfile( testCase.Folder, "MixedCase" );
            mkdir( folder )
            file = fullfile( folder, "Guide.MD" );
            copyfile( which( "docmaker.fspath" ), file )
            alias = fullfile( testCase.Folder, "mixedcase", "guide.md" );
            testCase.assumeTrue( isfile( alias ), ...
                "The test directory must accept alternate case." )

            testCase.verifyEqual( docmaker.fspath( [alias, file] ), ...
                [file, file] )
        end % tResolvesOrdinaryAlias

        function tRejectsMissingPath( testCase )
            file = fullfile( testCase.Folder, "Missing.md" );

            testCase.verifyError( @() docmaker.fspath( file ), ...
                "docmaker:NotFound" )
        end % tRejectsMissingPath

        function tNormalizesDriveLetter( testCase )
            testCase.assumeTrue( ispc(), "The test requires Windows." )
            root = string( getenv( "SystemDrive" ) ) + filesep;
            testCase.assumeTrue( strlength( root ) == 3 && isfolder( root ), ...
                "The test requires a Windows drive root." )

            testCase.verifyEqual( docmaker.fspath( lower( root ) ), ...
                upper( root ) )
        end % tNormalizesDriveLetter

        function tNormalizesUncShare( testCase )
            testCase.assumeTrue( ispc(), "The test requires Windows." )

            % Resolving a bare share name does not require a live share
            testCase.verifyEqual( ...
                docmaker.fspath( "\\DoCmAkErSeRvEr\MiXeDShare" ), ...
                "\\docmakerserver\mixedshare" )
        end % tNormalizesUncShare

        function tPrefersExactUnicodeMatch( testCase )
            files = createUnicodeFiles( testCase );

            testCase.verifyEqual( docmaker.fspath( files ), files )
        end % tPrefersExactUnicodeMatch

        function tKeepsAmbiguousUnicodeAlias( testCase )
            createUnicodeFiles( testCase );
            alias = fullfile( testCase.Folder, "k.md" );
            testCase.assumeTrue( isfile( alias ), ...
                "The test directory must accept the alternate spelling." )

            testCase.verifyEqual( docmaker.fspath( alias ), alias )
        end % tKeepsAmbiguousUnicodeAlias

        function tResolvesBelowUnlistableFolder( testCase )
            testCase.assumeTrue( isunix(), ...
                "The test uses UNIX folder permissions." )
            folder = fullfile( testCase.Folder, "Unlisted" );
            child = fullfile( folder, "Nested" );
            mkdir( child )
            file = fullfile( child, "Guide.md" );
            other = fullfile( testCase.Folder, "Other.md" );
            copyfile( which( "docmaker.fspath" ), file )
            copyfile( file, other )

            folderArg = "'" + replace( folder, "'", "'\''" ) + "'";
            testCase.addTeardown( @() testCase.verifyEqual( ...
                system( "chmod u+rwx " + folderArg ), 0, ...
                "Could not restore owner permissions for cleanup." ) );

            % Temporary CI diagnostics. Compare both permission operations.
            fprintf( "\nUnlistable-folder probe on %s, MATLAB %s\n", ...
                computer(), version( "-release" ) )
            probeFolder( "Before permission change", folder, folderArg, file );
            probeFileattrib( folder )
            probeFolder( "After fileattrib", folder, folderArg, file );

            % Restore owner access before trying chmod
            [status, msg] = system( "chmod u+rwx " + folderArg );
            testCase.assertEqual( status, 0, msg )
            [status, msg] = system( "chmod a-r " + folderArg );
            fprintf( "chmod a-r: status=%d %s\n", status, strtrim( msg ) )
            testCase.assertEqual( status, 0, msg )
            [exists, listingFailed] = probeFolder( ...
                "After chmod", folder, folderArg, file );
            testCase.assumeTrue( exists, ...
                "The fixture must allow access to the file by name." )
            testCase.assumeTrue( listingFailed, ...
                "The fixture must cause dir to throw a listing error." )

            query = fullfile( child, "guide.md" );
            if ~isfile( query )
                query = file;
            end
            testCase.verifyEqual( docmaker.fspath( [query, other] ), ...
                [file, other] )
        end % tResolvesBelowUnlistableFolder
    end % methods

    methods ( Access = private )
        function files = createUnicodeFiles( testCase )
            kelvin = string( char( 8490 ) ); % Kelvin sign U+212A
            names = ["K.md", kelvin + ".md"];
            files = fullfile( testCase.Folder, names );
            source = which( "docmaker.fspath" );
            copyfile( source, files(1) )
            copyfile( source, files(2) )

            d = dir( fullfile( testCase.Folder, "*" ) );
            testCase.assumeTrue( all( ismember( names, string( {d.name} ) ) ), ...
                "The test directory must store K and the Kelvin sign separately." )
            testCase.assumeTrue( all( strcmpi( cellstr( names ), 'k.md' ) ), ...
                "MATLAB must match both file names to k.md ignoring case." )
        end % createUnicodeFiles
    end % methods

end % classdef

function probeFileattrib( folder )
try
    [status, msg] = fileattrib( folder, "-r", "a" ); %#ok<FILEATTRIB>
    fprintf( "fileattrib -r a: status=%d\n", status )
    if ~status
        disp( msg )
    end
catch exception
    fprintf( "fileattrib -r a threw %s: %s\n", ...
        exception.identifier, exception.message )
end
end % probeFileattrib

function [exists, listingFailed] = probeFolder( label, folder, folderArg, file )
fprintf( "%s\n", label )
[status, msg] = system( "ls -ld " + folderArg );
fprintf( "  ls -ld: status=%d %s\n", status, strtrim( msg ) )
exists = isfile( file );
[fid, msg] = fopen( file, "r" );
if fid ~= -1
    fclose( fid );
end
fprintf( "  isfile=%d, fopen succeeded=%d %s\n", exists, fid ~= -1, msg )

[msg, id] = lastwarn();
cleanup = onCleanup( @() lastwarn( msg, id ) );
lastwarn( '', '' );
try
    d = dir( fullfile( char( folder ), '*' ) );
    listingFailed = false;
    fprintf( "  dir returned %d entries\n", numel( d ) )
catch exception
    listingFailed = true;
    fprintf( "  dir threw %s: %s\n", ...
        exception.identifier, exception.message )
end
[msg, id] = lastwarn();
if ~isempty( msg )
    fprintf( "  dir warned %s: %s\n", id, msg )
end
end % probeFolder
