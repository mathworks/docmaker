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
            direct = fullfile( folder, "Direct.md" );
            other = fullfile( testCase.Folder, "Other.md" );
            copyfile( which( "docmaker.fspath" ), file )
            copyfile( file, direct )
            copyfile( file, other )

            % Allow access by name while denying directory listings
            folderArg = "'" + replace( folder, "'", "'\''" ) + "'";
            testCase.addTeardown( @() testCase.verifyEqual( ...
                system( "chmod u+r " + folderArg ), 0, ...
                "Could not restore read permission for cleanup." ) );
            [status, msg] = system( "chmod a-r " + folderArg );
            testCase.assertEqual( status, 0, msg )
            stored = [direct, file];
            testCase.assumeTrue( all( isfile( stored ) ), ...
                "The fixture must allow access to the files by name." )
            try
                d = dir( fullfile( char( folder ), '*' ) );
                unlistable = isempty( d );
            catch
                unlistable = true;
            end
            testCase.assumeTrue( unlistable, ...
                "The fixture must prevent dir from listing the folder." )

            query = [fullfile( folder, "direct.md" ), ...
                fullfile( child, "guide.md" )];
            missing = ~isfile( query );
            query(missing) = stored(missing);
            testCase.verifyEqual( docmaker.fspath( [query, other] ), ...
                [query(1), file, other] )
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
