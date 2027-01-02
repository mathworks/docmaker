classdef tdocindex < tDocMaker
    %tdocindex Tests for docindex.
    %
    %   Copyright 2026-2027 The MathWorks, Inc.

    methods ( Test )

        function tIndexCreatesExpectedFiles( testCase )

            testCase.assumeTrue( ...
                ~isMATLABReleaseOlderThan( "R2022b" ), ...
                "builddocsearchdb cannot index the temporary test help " + ...
                "location in R2022a or earlier." )

            outputFile = docconvert( testCase.ExampleFile, ...
                "Root", testCase.Folder );
            docrun( outputFile )
            stale = fullfile( testCase.Folder, "helpsearch-v0_stale" );
            mkdir( stale )
            marker = fullfile( stale, "marker.txt" );
            copyfile( testCase.ExampleFile, marker )

            [files, folders] = docindex( "." );
            [filesAgain, foldersAgain] = docindex( "." );

            testCase.verifyEqual( files(1), ...
                fullfile( testCase.Folder, "info.xml" ), ...
                "docindex did not generate info.xml." )
            testCase.verifyEqual( files(2), ...
                fullfile( testCase.Folder, "helptoc.xml" ), ...
                "docindex did not generate helptoc.xml." )
            testCase.verifyEqual( folders, ...
                fullfile( testCase.Folder, "helpsearch-v4_en" ), ...
                "docindex did not generate the " + ...
                "documentation search database." )
            testCase.verifyEqual( filesAgain, files )
            testCase.verifyEqual( foldersAgain, folders )
            testCase.verifyTrue( isfolder( foldersAgain ) )
            testCase.verifyEqual( fileread( marker ), ...
                fileread( testCase.ExampleFile ) )

        end % tIndexCreatesExpectedFiles

        function tExcludesFootnotesFromHelpMetadata( testCase )
            [fileID, msg] = fopen( testCase.HelpTOCFile, "w" );
            testCase.assertNotEqual( fileID, -1, msg )
            closer = onCleanup( @() fclose( fileID ) );
            fprintf( fileID, '# Example Toolbox[^source]\n\n- [Guide](guide.md)\n\n[^source]: Source note.\n' );
            clear closer

            stub = fullfile( testCase.Folder, "stub" );
            mkdir( stub )
            [fileID, msg] = fopen( fullfile( stub, "builddocsearchdb.m" ), "w" );
            testCase.assertNotEqual( fileID, -1, msg )
            closer = onCleanup( @() fclose( fileID ) );
            fprintf( fileID, 'function builddocsearchdb(root)\nmkdir(root, ''helpsearch-v4_en'');\nend\n' );
            clear closer
            testCase.applyFixture( matlab.unittest.fixtures.PathFixture( stub ) );

            [files, ~] = docindex( testCase.Folder );

            parser = matlab.io.xml.dom.Parser();
            info = parser.parseFile( files(1) );
            name = info.getElementsByTagName( "name" ).node( 1 );
            testCase.verifyEqual( string( name.TextContent ), "Example" )
            toc = parser.parseFile( files(2) );
            entries = toc.getElementsByTagName( "tocitem" );
            testCase.assertEqual( entries.Length, 1 )
            testCase.verifyEqual( string( entries.node( 1 ).getAttribute( "target" ) ), "guide.html" )
            testCase.verifyEqual( string( entries.node( 1 ).TextContent ), "Guide" )
        end % tExcludesFootnotesFromHelpMetadata

        function tMissingTableOfContents( testCase )
            root = fullfile( testCase.Folder, "missing-toc" );
            mkdir( root )

            testCase.verifyError( @() docindex( root ), "docmaker:NotFound" )

            testCase.verifyFalse( isfile( fullfile( root, "info.xml" ) ) )
            testCase.verifyFalse( isfile( fullfile( root, "helptoc.xml" ) ) )
        end % tMissingTableOfContents

        function tRestoresDatabaseWhenBuildProducesNone( testCase )
            stub = fullfile( testCase.Folder, "stub" );
            mkdir( stub )
            [fileID, msg] = fopen( fullfile( stub, "builddocsearchdb.m" ), "w" );
            testCase.assertNotEqual( fileID, -1, msg )
            closer = onCleanup( @() fclose( fileID ) );
            fprintf( fileID, 'function builddocsearchdb(~)\nend\n' );
            clear closer
            testCase.applyFixture( matlab.unittest.fixtures.PathFixture( stub ) );
            stale = fullfile( testCase.Folder, "helpsearch-v0_stale" );
            mkdir( stale )
            marker = fullfile( stale, "marker.txt" );
            copyfile( testCase.ExampleFile, marker )

            testCase.verifyError( @() docindex( "." ), "docmaker:OperationFailed" )

            testCase.verifyEqual( fileread( marker ), ...
                fileread( testCase.ExampleFile ) )
        end % tRestoresDatabaseWhenBuildProducesNone

    end % methods ( Test )

end % classdef
