classdef tdocconvert < tDocMaker
    %tdocconvert Tests for docconvert.
    %
    %   Copyright 2026 The MathWorks, Inc.

    properties ( TestParameter )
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
    end % properties ( TestParameter )

    methods ( Test )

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

            output = docconvert( testCase.ExampleFile, "MathMode", mathMode, ...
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

            output = docconvert( testCase.ExampleFile, ...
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

        function tInterpreterLatexUpgradesOffRegardlessOfOptionOrder( testCase )

            markdownFile = fullfile( testCase.Folder, "Math.md" );
            testCase.writeLines( "$x$", markdownFile )

            output = docconvert( markdownFile, "Interpreter", "latex" );
            html = fileread( output );
            testCase.verifyTrue( contains( html, "resources/katex.min.js" ) )
            testCase.verifyTrue( contains( html, ...
                '<span class="math" data-math-style="inline">x</span>' ) )

            output = docconvert( markdownFile, ...
                "MathMode", "off", "Interpreter", "latex" );
            html = fileread( output );
            testCase.verifyTrue( contains( html, "resources/katex.min.js" ) )
            testCase.verifyTrue( contains( html, ...
                '<span class="math" data-math-style="inline">x</span>' ) )

            output = docconvert( markdownFile, ...
                "Interpreter", "latex", "MathMode", "off" );
            html = fileread( output );
            testCase.verifyTrue( contains( html, "resources/katex.min.js" ) )
            testCase.verifyTrue( contains( html, ...
                '<span class="math" data-math-style="inline">x</span>' ) )

        end % tInterpreterLatexUpgradesOffRegardlessOfOptionOrder

        function tInterpreterLatexPreservesExplicitMathModes( testCase )

            markdownFile = fullfile( testCase.Folder, "Math.md" );
            testCase.writeLines( "$x$", markdownFile )

            output = docconvert( markdownFile, ...
                "Interpreter", "latex", "MathMode", "plain" );
            html = fileread( output );
            testCase.verifyTrue( contains( html, "<p>$x$</p>" ) )
            testCase.verifyFalse( contains( html, "resources/katex.min.js" ) )

            output = docconvert( markdownFile, ...
                "Interpreter", "latex", "MathMode", "typeset" );
            html = fileread( output );
            testCase.verifyTrue( contains( html, "resources/katex.min.js" ) )
            testCase.verifyTrue( contains( html, ...
                '<span class="math" data-math-style="inline">x</span>' ) )

        end % tInterpreterLatexPreservesExplicitMathModes

        function tInterpreterNoneLeavesMathOff( testCase )

            markdownFile = fullfile( testCase.Folder, "Math.md" );
            testCase.writeLines( "$x$", markdownFile )

            output = docconvert( markdownFile, "Interpreter", "none" );
            html = fileread( output );
            testCase.verifyTrue( contains( html, "<p>$x$</p>" ) )
            testCase.verifyFalse( contains( html, "resources/katex.min.js" ) )

        end % tInterpreterNoneLeavesMathOff

        function tInterpreterRejectsUnsupportedValue( testCase )

            testCase.verifyError( ...
                @() docconvert( testCase.ExampleFile, ...
                    "Interpreter", "mathjax" ), ...
                "MATLAB:validators:mustBeMember" )

        end % tInterpreterRejectsUnsupportedValue

        function tCmarkConversionPreservesNonBreakingSpace( testCase )

            markdown = "a" + string( char( 160 ) ) + "b";
            markdownFile = fullfile( testCase.Folder, "NonBreakingSpace.md" );
            testCase.writeLines( markdown, markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "Converter", "cmark" );
            html = fileread( output );

            testCase.verifyTrue( contains( html, "<p>" + markdown + "</p>" ), ...
                "cmark conversion did not preserve the non-breaking space." )

        end % tCmarkConversionPreservesNonBreakingSpace

        function tLaTeXConversionProducesCorrectHTMLFile( testCase )

            output = docconvert( testCase.ExampleLaTeXFile, ...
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

            output = docconvert( testCase.ExampleLaTeXFile, ...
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
            copyfile( testCase.ExampleLaTeXFile, markdownFile )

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
            output = docconvert( testCase.ExampleLaTeXFile, "MathMode", "typeset", ...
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
