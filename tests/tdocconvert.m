classdef tdocconvert < tDocMaker
    %tdocconvert Tests for docconvert.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )

        function tBacktickMathPublishesWithRendererDelimiters( testCase )
            markdownFile = fullfile( testCase.Folder, "BacktickMath.md" );
            writelines( ["Inline: $`\text{cost $5} + x_i`$2"; ...
                ""; "Display: $$`a_i + b_j`$$"], markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "typeset" );
            html = fileread( output );
            config = fileread( fullfile( testCase.Folder, ...
                "resources", "mathjax-config.js" ) );

            testCase.verifyTrue( contains( html, ...
                "<p>Inline: $`\text{cost $5} + x_i`$2</p>" ) )
            testCase.verifyTrue( contains( html, ...
                "<p>Display: $$`a_i + b_j`$$</p>" ) )
            testCase.verifyTrue( contains( config, "['$`', '`$']" ) )
            testCase.verifyTrue( contains( config, "['$$`', '`$$']" ) )
        end

        function tPlainBacktickMathPreservesSource( testCase )
            markdownFile = fullfile( testCase.Folder, "PlainBacktickMath.md" );
            writelines( "$`\text{cost $5} + x_i`$2", markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "plain" );
            html = fileread( output );

            testCase.verifyTrue( contains( html, ...
                "<p>$`\text{cost $5} + x_i`$2</p>" ) )
            testCase.verifyFalse( contains( html, "mathjax-config.js" ) )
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
            testCase.verifyFalse( contains( html, "mathjax-config.js" ), ...
                "MathJax resources were included with MathMode off." )

        end % tConversionProducesHTMLFile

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
                "<p>$$ \int_{-\infty}^\infty f(x) dx = 1 $$</p>", ...
                "docconvert did not convert display LaTeX correctly." )
            testCase.verifyTrue( startsWith( raw(4), ...
                "<p>$$ \Phi = \frac{\dot{m}_{th} + " + ...
                "\dot{m}}{2} ht_{in} - \frac{\dot{m}_{th} - " + ...
                "\dot{m}}{2} ht_{out} $$</p>" ), ...
                "docconvert did not convert display LaTeX correctly." )
            testCase.verifyTrue( startsWith( raw(5), ...
                "<p>The cost was $2.00.</p>" ), ...
                "docconvert did not preserve non-math content." )

        end % tLaTeXConversionProducesCorrectHTMLFile

        function tPlainMathDoesNotLoadMathJax( testCase )

            output = docconvert( testCase.ExampleLaTeXFile, ...
                "Root", testCase.Folder, "MathMode", "plain" );
            html = fileread( output );

            testCase.verifyTrue( contains( html, "$ \sin^2x" ), ...
                "Plain mode did not preserve the math source." )
            testCase.verifyFalse( contains( html, "mathjax-config.js" ), ...
                "MathJax configuration was included in plain mode." )
            testCase.verifyFalse( contains( html, "tex-mml-chtml.js" ), ...
                "MathJax bundle was included in plain mode." )

        end % tPlainMathDoesNotLoadMathJax

        function tMathJaxScriptsLoadOnceForNestedPages( testCase )

            nestedFolder = fullfile( testCase.Folder, "guide" );
            mkdir( nestedFolder )
            markdownFile = fullfile( nestedFolder, "chapter.md" );
            copyfile( testCase.ExampleLaTeXFile, markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "typeset" );
            html = fileread( output );

            configFile = fullfile( testCase.Folder, ...
                "resources", "mathjax-config.js" );
            config = fileread( configFile );
            testCase.verifyFalse( contains( config, "tex-mml-chtml.js" ), ...
                "The MathJax configuration should not load the bundle." )

            configPath = "../resources/mathjax-config.js";
            bundlePath = "../resources/tex-mml-chtml.js";
            testCase.verifyEqual( count( html, configPath ), 1, ...
                "The MathJax configuration should be included once." )
            testCase.verifyEqual( count( html, bundlePath ), 1, ...
                "The MathJax bundle should be included once." )

            configIndex = strfind( html, configPath );
            bundleIndex = strfind( html, bundlePath );
            testCase.verifyLessThan( configIndex, bundleIndex, ...
                "The MathJax configuration must precede the bundle." )

        end % tMathJaxScriptsLoadOnceForNestedPages

        function tRestoresInlineLaTeXEmphasis( testCase )

            markdownFile = fullfile( testCase.Folder, "InlineLaTeX.md" );
            writelines( "$\dot{m}_{th} + \dot{m}_{out}$", markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "typeset" );
            html = fileread( output );

            testCase.verifyTrue( contains( html, ...
                "<p>$\dot{m}_{th} + \dot{m}_{out}$</p>" ), ...
                "docconvert did not restore underscores in inline LaTeX." )

        end % tRestoresInlineLaTeXEmphasis

        function tPreservesEscapedDollarSigns( testCase )

            markdownFile = fullfile( testCase.Folder, "EscapedDollar.md" );
            writelines( [ ...
                "Escaped: \$literal\$"; ...
                ""; ...
                "Code span: `\$literal\$`" ], markdownFile )

            output = docconvert( markdownFile, ...
                "Root", testCase.Folder, "MathMode", "typeset" );
            html = fileread( output );

            testCase.verifyTrue( contains( html, "Escaped: \$literal\$" ), ...
                "An escaped dollar pair was changed during conversion." )
            testCase.verifyTrue( contains( html, ...
                "<code>\$literal\$</code>" ), ...
                "An escaped dollar pair in code was changed during conversion." )

        end % tPreservesEscapedDollarSigns
        
    end % methods ( Test )

end % classdef
