classdef tdocconvert < matlab.unittest.TestCase
    %tdocconvert Tests for docconvert.
    %
    %   Copyright 2026-2027 The MathWorks, Inc.

    properties ( Access = private )
        Folder (1,1) string
    end

    properties ( Constant, Access = private )
        BaseCss = ["github-markdown.css", "docmaker.css", "copycode.css"]
        HighlightCss = ["github.min.css", "github-dark.min.css"]
        HighlightJs = ["highlight.min.js", "matlab.min.js", "highlight-render.js"]
    end

    methods ( TestMethodSetup )
        function applyFolderFixture( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            testCase.Folder = fixture.Folder;
        end
    end

    properties ( TestParameter )
        emptySelection = struct( ...
            'noInputs', @(~){}, ...
            'emptyArray', @(~){strings( 0, 1 )}, ...
            'unmatchedWildcard', @(folder){fullfile( folder, "*.md" )} )
        emptyResourceSelection = struct( ...
            'emptyArrays', @(~){strings( 1, 0 ), strings( 1, 0 )}, ...
            'unmatchedWildcards', @(folder){fullfile( folder, "*.css" ), ...
                fullfile( folder, "*.js" )} )
        assetOption = struct( ...
            'stylesheets', ["Stylesheets", ".css"], ...
            'scripts', ["Scripts", ".js"] )
        htmlAlias = struct( 'basename', "guide.html", 'extension', "Guide.HTML" )
        noMath = struct( ...
            'prose', "# Ordinary page" + newline() + "Some text.", ...
            'currency', "$20,000 and $30,000", ...
            'escapedDollars', "\$x\$", ...
            'code', "`$x$`" + newline() + newline() + ...
                "```text" + newline() + "$$x$$" + newline() + "```", ...
            'boundaries', "$ x$" + newline() + newline() + ...
                "$x $" + newline() + newline() + "$x$2", ...
            'partialMarkers', "<span class=""math"">x</span>" + ...
                "<span data-math-style=""inline"">y</span>" )
        mathSource = struct( ...
            'inline', "$x_i$", ...
            'display', "$$x^2$$", ...
            'backtick', "$`x$y`$", ...
            'fenced', "```math" + newline() + "x^2" + newline() + "```" )
        batchOrder = struct( 'mathLast', [1 2 3], 'mathFirst', [3 2 1] )
        mathMode = struct( 'off', "off", 'plain', "plain", 'typeset', "typeset" )
        unrenderedMode = struct( 'off', "off", 'plain', "plain" )
        highlightTheme = struct( ...
            'light', {{"light", "github.min.css", ""}}, ...
            'dark', {{"dark", "github-dark.min.css", ""}}, ...
            'automatic', {{"auto", ["github.min.css", "github-dark.min.css"], ...
                ["", "(prefers-color-scheme: dark)"]}} )
        taggedFence = struct( ...
            'markdown', {{"markdown", "# Heading"}}, ...
            'css', {{"css", ".callout { color: red; }"}}, ...
            'python', {{"python", "print(1)"}}, ...
            'unknown', {{"not-a-language", "Some text."}} )
    end % properties ( TestParameter )

    methods ( Test )

        function tEmptySelection( testCase, emptySelection )
            args = emptySelection( testCase.Folder );

            docconvert( args{:} );
            html = docconvert( args{:} );
            [htmlWithRoot, resources] = docconvert( args{:}, ...
                "Root", testCase.Folder );

            testCase.verifyEqual( html, strings( 0, 1 ) )
            testCase.verifyEqual( htmlWithRoot, strings( 0, 1 ) )
            testCase.verifyEqual( resources, "" )
            listing = dir( testCase.Folder );
            names = string( {listing.name} );
            testCase.verifyEmpty( setdiff( names, [".", ".."] ) )
        end % tEmptySelection

        function tEmptyResourceOptions( testCase, emptyResourceSelection )
            md = testCase.writeBatch( "Some text." );
            assets = emptyResourceSelection( testCase.Folder );

            html = docconvert( md, "Stylesheets", assets{1}, "Scripts", assets{2} );

            testCase.verifyEqual( html, replace( md, ".md", ".html" ) )
            testCase.assertTrue( isfile( html ) )
            contents = fileread( html );
            testCase.verifyTrue( contains( contents, "resources/copycode.css" ) )
            testCase.verifyTrue( contains( contents, "resources/copycode.js" ) )
        end % tEmptyResourceOptions

        function tWildcardResourceOptions( testCase )
            md = testCase.writeBatch( "Some text." );
            testCase.writeLines( "/* Custom style */", ...
                fullfile( testCase.Folder, "custom.css" ) )
            testCase.writeLines( "// Custom script", ...
                fullfile( testCase.Folder, "custom.js" ) )
            css = fullfile( testCase.Folder, "*.css" );
            js = fullfile( testCase.Folder, "*.js" );

            [html, resources] = docconvert( md, "Stylesheets", css, "Scripts", js );

            contents = fileread( html );
            testCase.verifyTrue( contains( contents, "resources/custom.css" ) )
            testCase.verifyTrue( contains( contents, "resources/custom.js" ) )
            testCase.verifyTrue( all( isfile( fullfile( resources, ...
                ["custom.css", "custom.js"] ) ) ) )
        end % tWildcardResourceOptions

        function tResourceLinksFromSameAndSiblingFolders( testCase )
            resources = fullfile( testCase.Folder, "resources" );
            sibling = fullfile( testCase.Folder, "Guide" );
            mkdir( resources )
            mkdir( sibling )
            md = fullfile( [resources, sibling], "Example.md" );
            testCase.writeLines( "Page in resources.", md(1) )
            testCase.writeLines( "Page in a sibling folder.", md(2) )

            html = docconvert( md, "Root", testCase.Folder );

            contents = string( fileread( html(1) ) );
            testCase.verifyTrue( contains( contents, 'href="copycode.css"' ) )
            testCase.verifyTrue( contains( contents, 'src="copycode.js"' ) )
            contents = string( fileread( html(2) ) );
            testCase.verifyTrue( contains( contents, ...
                'href="../resources/copycode.css"' ) )
            testCase.verifyTrue( contains( contents, ...
                'src="../resources/copycode.js"' ) )
        end % tResourceLinksFromSameAndSiblingFolders

        function tHighlightingSelectsTheme( testCase, highlightTheme )
            [theme, css, media] = deal( highlightTheme{:} );
            md = testCase.writeBatch( join( ["```matlab", "x = 1", "```"], newline ) );

            [page, resources] = docconvert( md, "Theme", theme );

            doc = testCase.parseHtml( fileread( page ) );
            links = docmaker.list2array( doc.getElementsByTagName( "link" ) );
            href = arrayfun( @(link) string( link.getAttribute( "href" ) ), links );
            themes = ["github.min.css", "github-dark.min.css"];
            selected = ismember( href, "resources/" + themes );
            actualMedia = arrayfun( @(link) string( link.getAttribute( "media" ) ), ...
                links(selected) );
            testCase.verifyEqual( href(selected).', "resources/" + css )
            testCase.verifyEqual( actualMedia.', media )
            copied = isfile( fullfile( resources, themes ) );
            testCase.verifyEqual( themes(copied), css )
        end % tHighlightingSelectsTheme

        function tMarkdownThemesUseSharedStylesheet( testCase, highlightTheme )
            theme = highlightTheme{1};
            rootPage = testCase.writeBatch( "# Theme" );
            nested = fullfile( testCase.Folder, "Nested" );
            mkdir( nested )
            nestedPage = fullfile( nested, "Page.md" );
            testCase.writeLines( "# Nested theme", nestedPage )

            [pages, resources] = docconvert( [rootPage; nestedPage], ...
                "Root", testCase.Folder, "Theme", theme );

            paths = ["resources/github-markdown.css"; "../resources/github-markdown.css"];
            for ii = 1:numel( pages )
                html = fileread( pages(ii) );
                testCase.verifySubstring( html, "href=""" + paths(ii) + """" )
                doc = testCase.parseHtml( html );
                body = doc.getElementsByTagName( "body" ).item( 0 );
                main = doc.getElementsByTagName( "main" ).item( 0 );
                testCase.verifyEqual( string( body.getAttribute( "data-theme" ) ), theme )
                testCase.verifyEqual( string( main.getAttribute( "data-theme" ) ), theme )
            end
            stylesheets = dir( fullfile( resources, "github-markdown*.css" ) );
            testCase.verifyEqual( string( {stylesheets.name} ), "github-markdown.css" )
            testCase.verifyTrue( isfile( fullfile( resources, "github-markdown-css.rights" ) ) )
        end % tMarkdownThemesUseSharedStylesheet

        function tTaggedFencesLoadHighlightRuntime( testCase, taggedFence )
            [tag, source] = deal( taggedFence{:} );
            md = testCase.writeBatch( join( ["```" + tag, source, "```"], newline ) );

            [page, resources] = docconvert( md, "Theme", "light" );

            html = fileread( page );
            testCase.verifySubstring( html, 'class="language-' + tag + '"' )
            testCase.verifySubstring( html, 'href="resources/github.min.css"' )
            doc = testCase.parseHtml( html );
            scripts = docmaker.list2array( doc.getElementsByTagName( "script" ) );
            src = arrayfun( @(script) string( script.getAttribute( "src" ) ), scripts );
            expected = ["highlight.min.js", "matlab.min.js", "highlight-render.js"];
            testCase.verifyEqual( src.', "resources/" + ["copycode.js", expected] )
            testCase.verifyTrue( all( isfile( fullfile( resources, expected ) ) ) )
        end % tTaggedFencesLoadHighlightRuntime

        function tHighlightingLinksAssetsByPage( testCase )
            matlab = join( ["```matlab", "disp(1)", "```"], newline );
            matlabUpper = replace( matlab, "```matlab", "```MATLAB" );
            markdown = join( ["```md", "# Heading", "```"], newline );
            root = testCase.Folder;
            md = testCase.writeBatch( ["A page with inline `code`."; markdown; matlabUpper] );
            mkdir( fullfile( root, "Nested" ) )
            md(4) = fullfile( root, "Nested", "Example.md" );
            testCase.writeLines( [matlab; ""; markdown; ""; "$x^2$"], md(4) )
            customStyle = fullfile( root, "custom.css" );
            testCase.writeLines( "/* Custom style */", customStyle )

            [log, pages, resources] = evalc( ...
                'docconvert( md, "MathMode", "typeset", "Stylesheets", customStyle )' );

            plain = fileread( pages(1) );
            top = fileread( pages(2) );
            upper = fileread( pages(3) );
            nested = fileread( pages(4) );
            baseCss = testCase.BaseCss;
            highlightCss = testCase.HighlightCss;
            highlightJs = testCase.HighlightJs;
            rootCss = "resources/" + [baseCss, highlightCss, "custom.css"];
            rootJs = "resources/" + ["copycode.js", highlightJs];

            testCase.verifySubstring( top, 'class="language-md"' )
            testCase.verifySubstring( upper, 'class="language-MATLAB"' )
            testCase.verifyPageAssets( plain, ...
                "resources/" + [baseCss, "custom.css"], "resources/copycode.js" )
            testCase.verifyPageAssets( top, rootCss, rootJs )
            testCase.verifyPageAssets( upper, rootCss, rootJs )
            testCase.verifyPageAssets( nested, ...
                "../resources/" + [baseCss, "katex.min.css", highlightCss, "custom.css"], ...
                "../resources/" + ["copycode.js", "katex.min.js", "katex-render.js", highlightJs] )

            highlightFiles = [highlightCss, highlightJs, "highlightjs.rights"];
            testCase.verifyTrue( all( isfile( fullfile( resources, highlightFiles ) ) ) )
            testCase.verifyFalse( isfolder( fullfile( resources, "highlightjs" ) ) )
            testCase.verifyEqual( count( log, fullfile( resources, "highlight.min.js" ) ), 1 )
            testCase.verifyEqual( count( log, fullfile( resources, "matlab.min.js" ) ), 1 )
            testCase.verifyEqual( string( fileread( fullfile( resources, "custom.css" ) ) ), ...
                "/* Custom style */" )
        end % tHighlightingLinksAssetsByPage

        function tHighlightingAssetsAbsentForUntaggedCode( testCase )
            md = testCase.writeBatch( join( ["```", "print(1)", "```"], newline ) );

            [page, resources] = docconvert( md );

            testCase.verifyPageAssets( fileread( page ), ...
                "resources/" + testCase.BaseCss, "resources/copycode.js" )
            testCase.verifyNoHighlightFiles( resources )
        end % tHighlightingAssetsAbsentForUntaggedCode

        function tSyntaxOffOmitsHighlightAssets( testCase )
            md = testCase.writeBatch( join( ...
                ["```matlab", "disp(1)", "```", "", "$x^2$"], newline ) );

            [page, resources] = docconvert( md, "Syntax", "off", "MathMode", "typeset" );

            html = fileread( page );
            testCase.verifyPageAssets( html, ...
                "resources/" + [testCase.BaseCss, "katex.min.css"], ...
                "resources/" + ["copycode.js", "katex.min.js", "katex-render.js"] )
            testCase.verifyNoHighlightFiles( resources )
            testCase.verifySubstring( html, ...
                "<pre><code class=""language-matlab"">disp(1)" + newline + "</code></pre>" )

            docrun( page );

            testCase.verifyNotEmpty( regexp( fileread( page ), ...
                'class="docmaker-output"><pre[^>]*>\s*1\s*</pre>', 'once' ) )
        end % tSyntaxOffOmitsHighlightAssets

        function tHighlightingPreservesDocrunSuppression( testCase )
            md = testCase.writeBatch( join( ["```matlab", "disp(91725)", "```", "", ...
                "```matlab", "disp(91726) ", "```", "", ...
                "```markdown", "disp(91727)", "```", "", ...
                "```matlab", "disp(91728)", "", "```", "", ...
                "```", "disp(91729)", "```"], newline ) );
            page = docconvert( md );

            docrun( page );

            html = fileread( page );
            testCase.verifyEqual( count( html, "docmaker-output" ), 1 )
            testCase.verifyNotEmpty( regexp( html, ...
                'docmaker-output"[^>]*><pre[^>]*>\s*91725\s*</pre>', 'once' ) )
            testCase.verifySubstring( html, "disp(91726) " + newline + "</code>" )
            testCase.verifySubstring( html, 'class="language-markdown">disp(91727)' )
            testCase.verifySubstring( html, "resources/highlight-render.js" )
        end % tHighlightingPreservesDocrunSuppression

        function tMixedCaseAssetExtensions( testCase )
            md = fullfile( testCase.Folder, "Example.md" );
            assetNames = ["custom.CSS", "custom.Js"];
            assets = fullfile( testCase.Folder, assetNames );
            testCase.writeLines( "Some text.", md )
            testCase.writeLines( "/* Custom style */", assets(1) )
            testCase.writeLines( "// Custom script", assets(2) )

            [html, resources] = docconvert( md, ...
                "Stylesheets", assets(1), "Scripts", assets(2) );

            testCase.verifyEqual( html, fullfile( testCase.Folder, "Example.html" ) )
            contents = fileread( html );
            testCase.verifyTrue( contains( contents, "resources/custom.CSS" ) )
            testCase.verifyTrue( contains( contents, "resources/custom.Js" ) )
            listing = dir( resources );
            testCase.verifyTrue( all( ismember( assetNames, string( {listing.name} ) ) ) )
        end % tMixedCaseAssetExtensions

        function tRejectsMixedCaseMarkdownBeforeWriting( testCase )
            names = ["first.md", "guide.MD"];
            md = fullfile( testCase.Folder, names );
            testCase.writeLines( "First page", md(1) )
            testCase.writeLines( "Uppercase extension", md(2) )
            html = fullfile( testCase.Folder, "guide.html" );
            testCase.writeLines( "Existing HTML", html )
            previous = fileread( html );

            testCase.verifyError( @() docconvert( md ), "docmaker:InvalidValue" )
            testCase.verifyError( @() docconvert( md(1), ...
                fullfile( testCase.Folder, "*.MD" ) ), "docmaker:InvalidValue" )

            testCase.verifyEqual( fileread( html ), previous )
            testCase.verifyFalse( isfile( fullfile( testCase.Folder, "first.html" ) ) )
            testCase.verifyFalse( isfolder( fullfile( testCase.Folder, "resources" ) ) )
        end % tRejectsMixedCaseMarkdownBeforeWriting

        function tWarnsOnUnverifiableFolderAndConverts( testCase )
            testCase.assumeTrue( isunix(), "The test uses POSIX folder permissions." )
            parent = fullfile( testCase.Folder, "Restricted" );
            child = fullfile( parent, "Child" );
            mkdir( child )
            md = fullfile( child, "Guide.md" );
            testCase.writeLines( "Guide page", md )
            parentArg = "'" + replace( parent, "'", "'\''" ) + "'";
            testCase.addTeardown( @() testCase.verifyEqual( ...
                system( "chmod u+r " + parentArg ), 0 ) );
            testCase.assertEqual( system( "chmod a-r " + parentArg ), 0 )
            testCase.assumeNotEqual( system( "ls " + parentArg + " 2>/dev/null" ), ...
                0, "The test requires an unlistable parent." )

            html = testCase.verifyWarning( ...
                @() docconvert( md, Root=testCase.Folder ), "docmaker:UnverifiedPath" );

            testCase.verifyEqual( html, fullfile( child, "Guide.html" ) )
            testCase.verifySubstring( fileread( html ), "Guide page" )
        end % tWarnsOnUnverifiableFolderAndConverts

        function tChecksStoredMarkdownExtensionForAliases( testCase )
            md = fullfile( testCase.Folder, ["Guide.md", "Wrong.MD"] );
            testCase.writeLines( "Guide page", md(1) )
            testCase.writeLines( "Wrong extension", md(2) )
            alias = fullfile( testCase.Folder, ["guide.MD", "wrong.md"] );
            testCase.assumeTrue( all( isfile( alias ) ), ...
                "The file system must accept alternate case." )

            testCase.verifyError( @() docconvert( alias ), "docmaker:InvalidValue" )
            testCase.verifyFalse( isfile( fullfile( testCase.Folder, "Guide.html" ) ) )
            testCase.verifyEqual( docconvert( alias(1) ), ...
                fullfile( testCase.Folder, "Guide.html" ) )
        end % tChecksStoredMarkdownExtensionForAliases

        function tReplacesExistingHtmlAlias( testCase, htmlAlias )
            md = fullfile( testCase.Folder, "Guide.md" );
            testCase.writeLines( "Guide page", md )
            fExisting = fullfile( testCase.Folder, htmlAlias );
            testCase.writeLines( "Existing HTML", fExisting )
            fHtml = fullfile( testCase.Folder, "Guide.html" );
            testCase.assumeTrue( isfile( fHtml ), ...
                "The test directory must accept alternate case." )

            html = docconvert( md );

            listing = dir( testCase.Folder );
            names = string( {listing.name} );
            testCase.verifyEqual( html, fHtml )
            testCase.verifyTrue( contains( fileread( fHtml ), "Guide page" ) )
            testCase.verifyTrue( ismember( "Guide.html", names ) )
            testCase.verifyFalse( ismember( htmlAlias, names ) )
        end % tReplacesExistingHtmlAlias

        function tPreservesDistinctHtmlFile( testCase, htmlAlias )
            md = fullfile( testCase.Folder, "Guide.md" );
            testCase.writeLines( "Guide page", md )
            fExisting = fullfile( testCase.Folder, htmlAlias );
            testCase.writeLines( "Existing HTML", fExisting )
            fHtml = fullfile( testCase.Folder, "Guide.html" );
            testCase.assumeFalse( isfile( fHtml ), ...
                "The test directory must distinguish alternate case." )

            html = docconvert( md );

            testCase.verifyEqual( html, fHtml )
            testCase.verifyTrue( contains( fileread( fHtml ), "Guide page" ) )
            testCase.verifyEqual( string( fileread( fExisting ) ), "Existing HTML" )
        end % tPreservesDistinctHtmlFile

        function tOverwritesExactHtmlDestination( testCase )
            md = fullfile( testCase.Folder, "Guide.md" );
            testCase.writeLines( "Guide page", md )
            fHtml = fullfile( testCase.Folder, "Guide.html" );
            testCase.writeLines( "Existing HTML", fHtml )

            html = docconvert( md );

            testCase.verifyEqual( html, fHtml )
            testCase.verifyTrue( contains( fileread( fHtml ), "Guide page" ) )
        end % tOverwritesExactHtmlDestination

        function tExactHtmlOverwriteKeepsFileEntry( testCase )
            md = fullfile( testCase.Folder, "Guide.md" );
            fHtml = fullfile( testCase.Folder, "Guide.html" );
            link = fullfile( testCase.Folder, "HardLink.html" );
            testCase.writeLines( "Guide page", md )
            testCase.writeLines( "Existing HTML", fHtml )
            if ispc
                command = sprintf( 'cmd.exe /d /c mklink /H "%s" "%s"', link, fHtml );
            else
                quote = @(p) "'" + replace( p, "'", "'\''" ) + "'";
                command = "ln " + quote( fHtml ) + " " + quote( link );
            end
            [status, message] = system( command );
            testCase.assumeEqual( status, 0, message )

            testCase.verifyEqual( docconvert( md ), fHtml )
            testCase.verifyEqual( fileread( link ), fileread( fHtml ) )
            testCase.verifySubstring( fileread( fHtml ), "Guide page" )
        end % tExactHtmlOverwriteKeepsFileEntry

        function tDeduplicatesOverlappingMarkdownSelections( testCase )
            md = testCase.writeBatch( "Some text." );
            pattern = fullfile( testCase.Folder, "*.md" );

            html = docconvert( md, pattern, md );

            testCase.verifyEqual( html, replace( md, ".md", ".html" ) )
        end % tDeduplicatesOverlappingMarkdownSelections

        function tWildcardRejectsResourceDirectory( testCase, assetOption )
            md = testCase.writeBatch( "Some text." );
            mkdir( fullfile( testCase.Folder, "custom" + assetOption(2) ) )
            pattern = fullfile( testCase.Folder, "*" + assetOption(2) );

            testCase.verifyError( @() docconvert( md, assetOption(1), pattern ), ...
                "docmaker:InvalidValue" )
            testCase.verifyFalse( isfile( replace( md, ".md", ".html" ) ) )
            testCase.verifyFalse( isfolder( fullfile( testCase.Folder, "resources" ) ) )
        end % tWildcardRejectsResourceDirectory

        function tWildcardRejectsMarkdownDirectory( testCase )
            testCase.writeBatch( "Some text." );
            mkdir( fullfile( testCase.Folder, "Example.md" ) )
            pattern = fullfile( testCase.Folder, "*.md" );

            testCase.verifyError( @() docconvert( pattern, "Root", testCase.Folder ), ...
                "docmaker:InvalidValue" )
            testCase.verifyEmpty( dir( fullfile( testCase.Folder, "*.html" ) ) )
            testCase.verifyFalse( isfolder( fullfile( testCase.Folder, "resources" ) ) )
        end % tWildcardRejectsMarkdownDirectory

        function tLiteralBatchSkipsKaTeX( testCase, mathMode )
            examples = struct2cell( tMarkdownConversion.LiteralCases );
            examples = vertcat( examples{:} );
            files = testCase.writeBatch( string( examples(:,1) ) );

            output = docconvert( files, "Root", testCase.Folder, "MathMode", mathMode );

            testCase.assertEqual( output, replace( files, ".md", ".html" ) )
            testCase.verifyLiteralPages( output, string( examples(:,2) ) )
        end

        function tOperatorBatchSkipsKaTeX( testCase, unrenderedMode )
            sources = string( struct2cell( tMarkdownConversion.OperatorSources ) );
            markdown = "$" + sources + "$";
            files = testCase.writeBatch( markdown );

            output = docconvert( files, "Root", testCase.Folder, "MathMode", unrenderedMode );

            testCase.assertEqual( output, replace( files, ".md", ".html" ) )
            testCase.verifyLiteralPages( output, markdown )
        end

        function tMathSourceSurvivesPublication( testCase )
            operatorSource = tMarkdownConversion.OperatorSources.atan2;
            price = "\text{price}=\$5";
            matrix = "\det\begin{pmatrix}a&b\\c&d\end{pmatrix}=ad-bc," + ...
                newline() + "\qquad" + newline() + "A\mathbf{v}=\lambda\mathbf{v}";
            file = fullfile( testCase.Folder, "MathSource.md" );
            testCase.writeLines( ["$" + operatorSource + "$"; ""; ...
                "$" + price + "$"; ""; "$$"; matrix; "$$"], file )

            output = docconvert( file, "Root", testCase.Folder, "MathMode", "typeset" );
            doc = testCase.parseHtml( fileread( output ) );
            spans = doc.getElementsByTagName( "span" );

            testCase.assertEqual( spans.Length, 3 )
            testCase.verifyEqual( [string( spans.item( 0 ).TextContent ); ...
                string( spans.item( 1 ).TextContent ); ...
                string( spans.item( 2 ).TextContent )], ...
                [operatorSource; price; newline() + matrix + newline()] )
            testCase.verifyEqual( [string( spans.item( 0 ).getAttribute( "data-math-style" ) ); ...
                string( spans.item( 1 ).getAttribute( "data-math-style" ) ); ...
                string( spans.item( 2 ).getAttribute( "data-math-style" ) )], ...
                ["inline"; "inline"; "display"] )
            testCase.verifyTrue( docmaker.hasclass( spans.item( 0 ), "math" ) )
            testCase.verifyTrue( docmaker.hasclass( spans.item( 1 ), "math" ) )
            testCase.verifyTrue( docmaker.hasclass( spans.item( 2 ), "math" ) )
        end

        function tTypesetWithoutMathSkipsKaTeX( testCase, noMath )
            markdownFile = fullfile( testCase.Folder, "NoMath.md" );
            testCase.writeLines( noMath, markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "typeset" );
            html = fileread( output );
            resources = fullfile( testCase.Folder, "resources" );

            testCase.verifyFalse( contains( html, "katex" ) )
            testCase.verifyFalse( any( isfile( fullfile( resources, ...
                ["katex.min.js", "katex-render.js", "katex.min.css", "katex.rights"] ) ) ) )
            testCase.verifyFalse( isfolder( fullfile( resources, "fonts" ) ) )
        end

        function tRecognizedMathLoadsKaTeX( testCase, mathSource )
            markdownFile = fullfile( testCase.Folder, "Math.md" );
            testCase.writeLines( mathSource, markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "typeset" );
            html = fileread( output );

            testCase.verifyEqual( count( html, "resources/katex.min.js" ), 1 )
            testCase.verifyEqual( count( html, "resources/katex-render.js" ), 1 )
            testCase.verifyEqual( count( html, "resources/katex.min.css" ), 1 )
        end

        function tMixedBatchIncludesKaTeXPerPage( testCase, batchOrder ) %#ok<INUSD> Used by evalc.
            files = fullfile( testCase.Folder, ["NoMath.md", "Math1.md", "Math2.md"] );
            testCase.writeLines( "Ordinary text.", files(1) )
            testCase.writeLines( "$x$", files(2) )
            testCase.writeLines( "$$y$$", files(3) )

            log = evalc( 'docconvert( files(batchOrder), "Root", testCase.Folder, "MathMode", "typeset" );' );
            noMathHtml = fileread( replace( files(1), ".md", ".html" ) );
            mathHtml1 = fileread( replace( files(2), ".md", ".html" ) );
            mathHtml2 = fileread( replace( files(3), ".md", ".html" ) );

            testCase.verifyFalse( contains( noMathHtml, "katex" ) )
            testCase.verifyEqual( count( mathHtml1, "resources/katex.min.js" ), 1 )
            testCase.verifyEqual( count( mathHtml2, "resources/katex.min.js" ), 1 )
            testCase.verifyEqual( count( log, "katex.min.js" ), 1 )
            testCase.verifyEqual( count( log, "katex.rights" ), 1 )
            testCase.verifyEqual( count( log, "github-markdown.css" ), 1 )
            testCase.verifyLessThan( strfind( log, "github-markdown.css" ), ...
                min( strfind( log, ".html" ) ) )
            testCase.verifyLessThan( strfind( log, "katex.min.js" ), ...
                min( [strfind( log, "Math1.html" ), strfind( log, "Math2.html" )] ) )
        end

        function tMathFreePreservesCustomResources( testCase, mathMode )
            customScript = fullfile( testCase.Folder, "custom.js" );
            customStyle = fullfile( testCase.Folder, "custom.css" );
            testCase.writeLines( "// Custom script", customScript )
            testCase.writeLines( "/* Custom style */", customStyle )

            output = docconvert( testCase.copyExample( "Example.md" ), "MathMode", mathMode, ...
                "Scripts", customScript, "Stylesheets", customStyle );
            html = fileread( output );

            testCase.verifyEqual( count( html, "resources/custom.js" ), 1 )
            testCase.verifyEqual( count( html, "resources/custom.css" ), 1 )
            testCase.verifyFalse( contains( html, "katex" ) )
            testCase.verifyEqual( count( html, "resources/copycode.js" ), 1 )
            testCase.verifyLessThan( strfind( html, "resources/copycode.js" ), ...
                strfind( html, "resources/custom.js" ) )
        end

        function tBacktickMathPublishesAsStructuredMath( testCase )
            markdownFile = fullfile( testCase.Folder, "BacktickMath.md" );
            testCase.writeLines( ["Inline: $`\text{cost $5} + x_i`$2"; ...
                ""; "Display: $$`a_i + b_j`$$"], markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "typeset" );
            html = fileread( output );
            testCase.verifyTrue( contains( html, ...
                '<p>Inline: <span class="math" data-math-style="inline">' + ...
                "\text{cost $5} + x_i</span>2</p>" ) )
            testCase.verifyTrue( contains( html, ...
                '<p>Display: <span class="math" data-math-style="display">' + ...
                "a_i + b_j</span></p>" ) )
            testCase.verifyFalse( contains( html, "auto-render.min.js" ) )
        end

        function tPlainBacktickMathPreservesSource( testCase )
            markdownFile = fullfile( testCase.Folder, "PlainBacktickMath.md" );
            testCase.writeLines( "$`\text{cost $5} + x_i`$2", markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "plain" );
            html = fileread( output );

            testCase.verifyTrue( contains( html, ...
                "<p>$`\text{cost $5} + x_i`$2</p>" ) )
            testCase.verifyFalse( contains( html, "katex" ) )
        end

        function tConversionProducesHTMLFile( testCase )

            output = docconvert( testCase.copyExample( "Example.md" ), ...
                "Root", testCase.Folder );
            testCase.verifyTrue( isfile( output ), ...
                "docconvert failed to produce a file." )

            [~, ~, ext] = fileparts( output );
            testCase.verifyEqual( ext, ".html", ...
                "docconvert failed to produce an HTML document." )
            html = fileread( output );
            testCase.verifyFalse( contains( html, "katex" ), ...
                "KaTeX resources were included with MathMode off." )
            testCase.verifyFalse( isfolder( fullfile( testCase.Folder, "resources", "fonts" ) ) )

        end % tConversionProducesHTMLFile

        function tPublishesFootnoteLinks( testCase )

            markdownFile = fullfile( testCase.Folder, "Footnote.md" );
            testCase.writeLines( ["See the note.[^note]"; ""; ...
                "[^note]: See the [guide](guide.md)."], markdownFile )

            output = docconvert( markdownFile, "Root", testCase.Folder );
            html = fileread( output );

            testCase.verifySubstring( html, ' href="#fn-1"' )
            testCase.verifySubstring( html, ' id="fn-1"' )
            testCase.verifySubstring( html, ' href="#fnref-1"' )
            testCase.verifySubstring( html, ' id="fnref-1"' )
            testCase.verifySubstring( html, ' href="guide.html"' )

        end % tPublishesFootnoteLinks

        function tRewritesPercentEncodedMarkdownLink( testCase )

            markdownFile = fullfile( testCase.Folder, "EncodedLink.md" );
            testCase.writeLines( ...
                "[Guide](guide%20intro.md?view=%2F#setup%20steps)", markdownFile )

            output = docconvert( markdownFile, "Root", testCase.Folder );
            html = fileread( output );

            testCase.verifyTrue( contains( html, ...
                'href="guide%20intro.html?view=%2F#setup%20steps"' ) )

        end % tRewritesPercentEncodedMarkdownLink

        function tCmarkConversionPreservesNonBreakingSpace( testCase )

            markdown = "a" + string( char( 160 ) ) + "b";
            markdownFile = fullfile( testCase.Folder, "NonBreakingSpace.md" );
            testCase.writeLines( markdown, markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder );
            html = fileread( output );

            testCase.verifyTrue( contains( html, "<p>" + markdown + "</p>" ), ...
                "cmark conversion did not preserve the non-breaking space." )

        end % tCmarkConversionPreservesNonBreakingSpace

        function tLaTeXConversionProducesCorrectHTMLFile( testCase )

            output = docconvert( testCase.copyExample( "LaTeXExample.md" ), ...
                "Root", testCase.Folder, ...
                "MathMode", "typeset" );
            testCase.verifyTrue( isfile( output ), ...
                "docconvert failed to produce a file from a " + ...
                "Markdown file containing LaTeX." )
            [~, ~, ext] = fileparts( output );
            testCase.verifyEqual( ext, ".html", ...
                "docconvert failed to produce an HTML document " + ...
                "from a Markdown file containing LaTeX." )

            raw = readlines( output );
            testCase.verifyEqual( raw(2), ...
                "<p>$ \sin^2x + \cos^2x = 1 $</p>", ...
                "docconvert did not convert inline LaTeX correctly." )
            testCase.verifyEqual( raw(3), ...
                '<p><span class="math" data-math-style="display">' + ...
                " \int_{-\infty}^\infty f(x) dx = 1 </span></p>", ...
                "docconvert did not convert display LaTeX correctly." )
            testCase.verifyTrue( startsWith( raw(4), ...
                '<p><span class="math" data-math-style="display">' + ...
                " \Phi = \frac{\dot{m}_{th} + " + ...
                "\dot{m}}{2} ht_{in} - \frac{\dot{m}_{th} - " + ...
                "\dot{m}}{2} ht_{out} </span></p>" ), ...
                "docconvert did not convert display LaTeX correctly." )
            testCase.verifyTrue( startsWith( raw(5), ...
                "<p>The cost was $2.00.</p>" ), ...
                "docconvert did not preserve non-math content." )

        end % tLaTeXConversionProducesCorrectHTMLFile

        function tPlainMathDoesNotLoadKaTeX( testCase )

            output = docconvert( testCase.copyExample( "LaTeXExample.md" ), ...
                "Root", testCase.Folder, "MathMode", "plain" );
            html = fileread( output );

            testCase.verifyTrue( contains( html, "$ \sin^2x" ), ...
                "Plain mode did not preserve the math source." )
            testCase.verifyFalse( contains( html, "katex" ), ...
                "KaTeX resources were included in plain mode." )
            testCase.verifyFalse( isfile( ...
                fullfile( testCase.Folder, "resources", "katex.rights" ) ) )

        end % tPlainMathDoesNotLoadKaTeX

        function tKaTeXResourcesResolveForNestedPages( testCase )

            nestedFolder = fullfile( testCase.Folder, "guide" );
            mkdir( nestedFolder )
            markdownFile = fullfile( nestedFolder, "chapter.md" );
            copyfile( testCase.copyExample( "LaTeXExample.md" ), markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "typeset" );
            html = fileread( output );

            bundlePath = "../resources/katex.min.js";
            adapterPath = "../resources/katex-render.js";
            testCase.verifyEqual( count( html, bundlePath ), 1 )
            testCase.verifyEqual( count( html, adapterPath ), 1 )
            testCase.verifyEqual( count( html, "../resources/katex.min.css" ), 1 )
            testCase.verifyLessThan( strfind( html, bundlePath ), ...
                strfind( html, adapterPath ) )
            resources = fullfile( testCase.Folder, "resources" );
            testCase.verifyTrue( isfile( fullfile( resources, "katex.rights" ) ) )
            css = fileread( fullfile( resources, "katex.min.css" ) );
            fontPaths = regexp( css, 'url\((fonts/[^)]+\.woff2)\)', 'tokens' );
            fontPaths = string( [fontPaths{:}] );
            testCase.verifyNotEmpty( fontPaths )
            testCase.verifyTrue( all( isfile( fullfile( resources, fontPaths ) ) ) )
            testCase.verifyFalse( contains( html, "mathjax" ) )
            testCase.verifyFalse( contains( html, "tex-mml-chtml" ) )

        end % tKaTeXResourcesResolveForNestedPages

        function tRestoresInlineLaTeXEmphasis( testCase )

            markdownFile = fullfile( testCase.Folder, "InlineLaTeX.md" );
            testCase.writeLines( "$\dot{m}_{th} + \dot{m}_{out}$", markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "typeset" );
            html = fileread( output );

            testCase.verifyTrue( contains( html, ...
                '<p><span class="math" data-math-style="inline">' + ...
                "\dot{m}_{th} + \dot{m}_{out}</span></p>" ), ...
                "docconvert did not restore underscores in inline LaTeX." )

        end % tRestoresInlineLaTeXEmphasis

        function tPreservesEscapedDollarSigns( testCase )

            markdownFile = fullfile( testCase.Folder, "EscapedDollar.md" );
            testCase.writeLines( [ ...
                "Escaped: \$literal\$"; ...
                ""; ...
                "Code span: `\$literal\$`" ], markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "typeset" );
            html = fileread( output );

            testCase.verifyTrue( contains( html, "Escaped: $literal$" ), ...
                "An escaped dollar pair was changed during conversion." )
            testCase.verifyTrue( contains( html, ...
                "<code>\$literal\$</code>" ), ...
                "An escaped dollar pair in code was changed during conversion." )

        end % tPreservesEscapedDollarSigns

        function tTypesetRetainsCurrencyAndBoundaryProbes( testCase )

            file = fullfile( testCase.Folder, "Currency.md" );
            testCase.writeLines( ["$20,000 and $30,000"; ""; "$2390985 and $2+2$"; ...
                ""; "$ x$"; ""; "$x $"; ""; "$x$2"], file )
            output = docconvert( file, "MathMode", "typeset" );
            html = fileread( output );

            testCase.verifyTrue( contains( html, "<p>$20,000 and $30,000</p>" ) )
            testCase.verifyTrue( contains( html, "<p>$2390985 and <span class=""math"" " + ...
                "data-math-style=""inline"">2+2</span></p>" ) )
            testCase.verifyTrue( contains( html, "<p>$ x$</p>" ) )
            testCase.verifyTrue( contains( html, "<p>$x $</p>" ) )
            testCase.verifyTrue( contains( html, "<p>$x$2</p>" ) )

        end % tTypesetRetainsCurrencyAndBoundaryProbes

        function tKaTeXPreservesCustomResources( testCase )

            customScript = fullfile( testCase.Folder, "custom.js" );
            customStyle = fullfile( testCase.Folder, "custom.css" );
            testCase.writeLines( "// Custom script", customScript )
            testCase.writeLines( "/* Custom style */", customStyle )
            output = docconvert( testCase.copyExample( "LaTeXExample.md" ), "MathMode", "typeset", ...
                "Scripts", customScript, "Stylesheets", customStyle );
            html = fileread( output );

            testCase.verifyEqual( count( html, "resources/custom.js" ), 1 )
            testCase.verifyEqual( count( html, "resources/custom.css" ), 1 )
            testCase.verifyEqual( count( html, "resources/katex.min.js" ), 1 )
            testCase.verifyEqual( count( html, "resources/katex.min.css" ), 1 )
            testCase.verifyEqual( count( html, "resources/copycode.js" ), 1 )
            testCase.verifyLessThan( strfind( html, "resources/copycode.js" ), ...
                strfind( html, "resources/custom.js" ) )
            testCase.verifyLessThan( strfind( html, "resources/katex.min.css" ), ...
                strfind( html, "resources/custom.css" ) )
            testCase.verifyLessThan( strfind( html, "resources/copycode.js" ), ...
                strfind( html, "resources/katex.min.js" ) )
            testCase.verifyLessThan( strfind( html, "resources/katex.min.js" ), ...
                strfind( html, "resources/katex-render.js" ) )
            testCase.verifyLessThan( strfind( html, "resources/katex-render.js" ), ...
                strfind( html, "resources/custom.js" ) )

        end % tKaTeXPreservesCustomResources

    end % methods ( Test )

    methods ( Access = private )

        function file = copyExample( testCase, name )
            testsFolder = fileparts( mfilename( "fullpath" ) );
            file = fullfile( testCase.Folder, name );
            copyfile( fullfile( testsFolder, name ), file )
        end

        function files = writeBatch( testCase, markdown )
            files = fullfile( testCase.Folder, "Page" + (1:numel( markdown ))' + ".md" );
            for ii = 1:numel( markdown )
                testCase.writeLines( markdown(ii), files(ii) )
            end
        end

        function verifyLiteralPages( testCase, output, expectedText )
            for ii = 1:numel( output )
                html = fileread( output(ii) );
                doc = testCase.parseHtml( html );
                paragraphs = doc.getElementsByTagName( "p" );
                testCase.assertEqual( paragraphs.Length, 1, output(ii) )
                testCase.verifyEqual( string( paragraphs.item( 0 ).TextContent ), ...
                    expectedText(ii), output(ii) )
                testCase.verifyEqual( doc.getElementsByTagName( "span" ).Length, 0, output(ii) )
                testCase.verifyFalse( contains( html, "katex" ), output(ii) )
            end
            resources = fullfile( testCase.Folder, "resources" );
            testCase.verifyFalse( any( isfile( fullfile( resources, ...
                ["katex.min.js", "katex-render.js", "katex.min.css", "katex.rights"] ) ) ) )
            testCase.verifyFalse( isfolder( fullfile( resources, "fonts" ) ) )
        end

        function verifyNoHighlightFiles( testCase, resources )
            files = [testCase.HighlightCss, testCase.HighlightJs, "highlightjs.rights"];
            testCase.verifyEmpty( files(isfile( fullfile( resources, files ) )) )
        end % verifyNoHighlightFiles

        function verifyPageAssets( testCase, html, css, js )
            doc = testCase.parseHtml( html );
            links = docmaker.list2array( doc.getElementsByTagName( "link" ) );
            isStylesheet = arrayfun( ...
                @(link) string( link.getAttribute( "rel" ) ) == "stylesheet", links );
            href = arrayfun( @(link) string( link.getAttribute( "href" ) ), links(isStylesheet) );
            scripts = docmaker.list2array( doc.getElementsByTagName( "script" ) );
            src = arrayfun( @(script) string( script.getAttribute( "src" ) ), scripts );
            testCase.verifyEqual( href.', css )
            testCase.verifyEqual( src.', js )
        end % verifyPageAssets

        function doc = parseHtml( ~, html )
            parser = matlab.io.xml.dom.Parser();
            parser.Configuration.AllowDoctype = true;
            doc = parser.parseString( html );
        end

        function writeLines( ~, lines, filename )

            fileID = fopen( char( filename ), "w" );
            if fileID == -1
                error( "tdocconvert:FileOpenFailed", ...
                    "Could not open file for writing: %s", char( filename ) )
            end
            fileCloser = onCleanup( @() fclose( fileID ) );
            text = join( string( lines ), newline() );
            fprintf( fileID, "%s", char( text ) );

        end % writeLines

    end % methods ( Access = private )

end % classdef
