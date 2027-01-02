classdef tdocdelete < tDocMaker
    %tdocdelete Tests for docdelete.
    %
    %   Copyright 2026-2027 The MathWorks, Inc.

    methods ( Test )

        function tDeletionIsWarningFree( testCase )

            deleter = @() docdelete( testCase.Folder );
            testCase.fatalAssertWarningFree( deleter, ...
                "docdelete was not warning-free when called on a" + ...
                " temporary folder." )

        end % tDeletionIsWarningFree

        function tMarkdownDirectoryPreservesHtml( testCase )
            nested = fullfile( testCase.Folder, "nested" );
            markdown = fullfile( nested, "Example.md" );
            html = fullfile( nested, "Example.html" );
            mkdir( markdown )
            copyfile( testCase.ExampleFile, html )

            [files, folders] = docdelete( testCase.Folder );

            testCase.verifyTrue( isfolder( markdown ) )
            testCase.verifyTrue( isfile( html ) )
            testCase.verifyEqual( files, strings( 0, 1 ) )
            testCase.verifyEqual( folders, strings( 0, 1 ) )
        end % tMarkdownDirectoryPreservesHtml

        function tMatchesHtmlByFolderAndStem( testCase )
            nested = fullfile( testCase.Folder, "nested" );
            mkdir( nested )
            md = fullfile( nested, "guide.md.notes.MD" );
            html = fullfile( nested, "guide.md.notes.HTML" );
            otherHtml = fullfile( testCase.Folder, "guide.md.notes.HTML" );
            copyfile( testCase.ExampleFile, md )
            copyfile( testCase.ExampleFile, html )
            copyfile( testCase.ExampleFile, otherHtml )

            files = docdelete( testCase.Folder );

            testCase.verifyEqual( files, html )
            testCase.verifyFalse( isfile( html ) )
            testCase.verifyTrue( all( isfile( [md, otherHtml] ) ) )
        end % tMatchesHtmlByFolderAndStem

        function tForceRemovesUnmatchedHtml( testCase )
            nested = fullfile( testCase.Folder, "nested" );
            mkdir( nested )
            html = fullfile( nested, "Handwritten.HtMl" );
            copyfile( testCase.ExampleFile, html )

            defaultFiles = docdelete( testCase.Folder );

            testCase.verifyEmpty( defaultFiles )
            testCase.assertTrue( isfile( html ) )

            forcedFiles = docdelete( testCase.Folder, Force=true );

            testCase.verifyEqual( forcedFiles, html )
            testCase.verifyFalse( isfile( html ) )
            testCase.verifyTrue( isfile( testCase.ExampleFile ) )
        end % tForceRemovesUnmatchedHtml

        function tRelativeRootCanBeCleanedTwice( testCase )
            root = fullfile( testCase.Folder, "docs" );
            optionalFolder = fullfile( root, "helptoc.xml" );
            searchFolder = fullfile( root, "helpsearch-v4_en" );
            mkdir( optionalFolder )
            mkdir( searchFolder )
            expectedFiles = fullfile( root, ...
                ["Example.html"; "info.xml"; "custom_toolbox.json"] );
            keptFiles = fullfile( root, ...
                ["Example.Md"; "resources"; "helpsearch-v4.txt"] );
            copyfile( testCase.ExampleFile, expectedFiles(1) )
            copyfile( testCase.ExampleFile, expectedFiles(2) )
            copyfile( testCase.ExampleFile, expectedFiles(3) )
            copyfile( testCase.ExampleFile, keptFiles(1) )
            copyfile( testCase.ExampleFile, keptFiles(2) )
            copyfile( testCase.ExampleFile, keptFiles(3) )

            [files, folders] = docdelete( "docs" );
            [filesAgain, foldersAgain] = docdelete( "docs" );

            testCase.verifyEqual( files, expectedFiles )
            testCase.verifyEqual( folders, searchFolder )
            testCase.verifyFalse( any( isfile( expectedFiles ) ) )
            testCase.verifyFalse( isfolder( searchFolder ) )
            testCase.verifyTrue( all( isfile( keptFiles ) ) )
            testCase.verifyTrue( isfolder( optionalFolder ) )
            testCase.verifyEqual( filesAgain, strings( 0, 1 ) )
            testCase.verifyEqual( foldersAgain, strings( 0, 1 ) )
        end % tRelativeRootCanBeCleanedTwice

        function tReportsStoredArtifactPaths( testCase )
            root = fullfile( testCase.Folder, "Docs" );
            expectedFiles = fullfile( root, ...
                ["info.xml"; "helptoc.xml"; "helpindex.xml"; "custom_toolbox.json"] );
            expectedFolder = fullfile( root, "resources" );
            mkdir( expectedFolder )
            copyfile( testCase.ExampleFile, expectedFiles(1) )
            copyfile( testCase.ExampleFile, expectedFiles(2) )
            copyfile( testCase.ExampleFile, expectedFiles(3) )
            copyfile( testCase.ExampleFile, expectedFiles(4) )
            testCase.assumeTrue( ...
                isfolder( "docs" ), ...
                "The test directory must accept alternate case." )

            [log, files, folders] = evalc( 'docdelete( "docs" )' );

            testCase.verifyEqual( files, expectedFiles )
            testCase.verifyEqual( folders, expectedFolder )
            testCase.verifyEqual( splitlines( strip( string( log ), "right" ) ), ...
                "[-] " + [expectedFiles; expectedFolder] )
        end % tReportsStoredArtifactPaths

        function tFilesAreRemovedAfterConversion( testCase )

            docconvert( testCase.ExampleFile, "Root", testCase.Folder )
            [removedFiles, removedFolders] = docdelete( testCase.Folder );
            testCase.verifyEqual( removedFiles, ...
                fullfile( testCase.Folder, "Example.html" ), ...
                "docdelete did not delete the example HTML document." )
            testCase.verifyEqual( removedFolders, ...
                fullfile( testCase.Folder, "resources" ), ...
                "docdelete did not delete the resources folder." )

        end % tFilesAreRemovedAfterConversion

        function tFilesAreRemovedAfterCompleteBuild( testCase )

            testCase.assumeTrue( ...
                ~isMATLABReleaseOlderThan( "R2022b" ), ...
                "builddocsearchdb cannot index the temporary test help " + ...
                "location in R2022a or earlier." )

            outputFiles = docconvert( testCase.ExampleFile, ...
                "Root", testCase.Folder );
            docrun( outputFiles )
            docindex( testCase.Folder )
            [removedFiles, removedFolders] = docdelete( testCase.Folder );
            testCase.verifyEqual( removedFiles(1), ...
                fullfile( testCase.Folder, "Example.html" ), ...
                "docdelete did not delete the example HTML document." )
            testCase.verifyEqual( removedFiles(2), ...
                fullfile( testCase.Folder, "info.xml" ), ...
                "docdelete did not delete info.xml." )
            testCase.verifyEqual( removedFiles(3), ...
                fullfile( testCase.Folder, "helptoc.xml" ), ...
                "docdelete did not delete helptoc.xml." )
            testCase.verifyEqual( removedFolders(1), ...
                fullfile( testCase.Folder, "resources" ), ...
                "docdelete did not delete the resources folder." )
            testCase.verifyEqual( removedFolders(2), ...
                fullfile( testCase.Folder, "helpsearch-v4_en" ), ...
                "docdelete did not delete the " + ...
                "documentation search database." )

        end % tFilesAreRemovedAfterCompleteBuild

    end % methods ( Test )

end % classdef
