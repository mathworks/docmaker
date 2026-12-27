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
                "docmaker:InvalidInput" )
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

            % Allow access by name while denying directory listings
            testCase.addTeardown( @() fileattrib( folder, "+r", "u" ) ); %#ok<*FILEATTRIB>
            ok = fileattrib( folder, "-r", "a" );
            testCase.assumeTrue( ok && isfile( file ), ...
                "The fixture must allow access to the file by name." )
            try
                [~] = dir( fullfile( folder, "*" ) );
                listingFailed = false;
            catch
                listingFailed = true;
            end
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
