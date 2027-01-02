classdef tDocMaker < matlab.unittest.TestCase
    %tDocMaker Infrastructure for DocMaker tests.
    %
    %   Copyright 2026-2027 The MathWorks, Inc.

    properties ( Access = protected )
        % Temporary folder.
        Folder(:, 1) string {mustBeFolder}
        % Example Markdown document.
        ExampleFile(:, 1) string {mustBeFile}
        % Example Markdown document with LaTeX.
        ExampleLaTeXFile(:, 1) string {mustBeFile}
        % Example help table of contents file.
        HelpTOCFile(:, 1) string {mustBeFile}
    end % properties ( Access = protected )

    methods ( TestMethodSetup )

        function applyFolderFixture( testCase )

            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.WorkingFolderFixture() );
            testCase.Folder = fixture.Folder;

        end % applyFolderFixture

        function copyExampleMarkdownFiles( testCase )

            testsFolder = fileparts( mfilename( "fullpath" ) );
            exampleMD = fullfile( testsFolder, "Example.md" );
            latexMD = fullfile( testsFolder, "LaTeXExample.md" );
            helptocMD = fullfile( testsFolder, "helptoc.md" );
            copyfile( exampleMD, testCase.Folder )
            copyfile( latexMD, testCase.Folder )
            copyfile( helptocMD, testCase.Folder )
            testCase.ExampleFile = ...
                fullfile( testCase.Folder, "Example.md" );
            testCase.ExampleLaTeXFile = ...
                fullfile( testCase.Folder, "LaTeXExample.md" );
            testCase.HelpTOCFile = ...
                fullfile( testCase.Folder, "helptoc.md" );

        end % copyExampleMarkdownFiles

    end % methods ( TestMethodSetup )

end % classdef
