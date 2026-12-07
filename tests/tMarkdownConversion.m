classdef tMarkdownConversion < matlab.unittest.TestCase
    %tMarkdownConversion Tests for local Markdown conversion.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )

        function tCmarkMexRejectsInvalidInputCount( testCase )

            testCase.verifyError( ...
                @() docmaker.cmarkmd2html(), ...
                "MATLAB:narginchk:notEnoughInputs" )
            testCase.verifyError( ...
                @() docmaker.cmarkmd2html( "test", true, "extra" ), ...
                "MATLAB:narginchk:tooManyInputs" )

        end % tCmarkMexRejectsInvalidInputCount

        function tCmarkMexRejectsInvalidInputType( testCase )

            testCase.verifyError( ...
                @() docmaker.cmarkmd2html( 42 ), ...
                "docmaker:InvalidValue" )

        end % tCmarkMexRejectsInvalidInputType

        function tCmarkMexRejectsTooManyOutputs( testCase )

            testCase.verifyError( ...
                @() testCase.callCmarkMexWithTwoOutputs(), ...
                "MATLAB:nargoutchk:tooManyOutputs" )

        end % tCmarkMexRejectsTooManyOutputs


        function tCmarkMexPreservesEmojiInsideFence( testCase )

            markdown = strjoin( [ ...
                "```matlab"; ...
                "```not-a-closer"; ...
                ":smile:"; ...
                "```" ], newline() );
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )

        end % tCmarkMexPreservesEmojiInsideFence

        function tCmarkMexExpandsEmojiAfterFenceWithLfAndCrLf( testCase )

            lineEndings = { newline(), char( [13 10] ) };
            for ii = 1:numel( lineEndings )
                markdown = strjoin( [ ...
                    "```matlab"; ...
                    ":smile:"; ...
                    "```"; ...
                    ":smile:" ], lineEndings{ii} );
                html = string( docmaker.cmarkmd2html( markdown ) );

                testCase.verifyEqual( count( html, ":smile:" ), 1, ...
                    "The shortcode inside the code block must stay literal." )
                testCase.verifyTrue( contains( html, "😄" ), ...
                    "The shortcode after the code block must be expanded." )
            end

        end % tCmarkMexExpandsEmojiAfterFenceWithLfAndCrLf

        function tCmarkMexExpandsEmojiInTableWithLfAndCrLf( testCase )

            lineEndings = { newline(), char( [13 10] ) };
            for ii = 1:numel( lineEndings )
                markdown = strjoin( [ ...
                    "| emoji |"; ...
                    "| --- |"; ...
                    "| :smile: |" ], lineEndings{ii} );
                html = string( docmaker.cmarkmd2html( markdown ) );

                testCase.verifyTrue( contains( html, "😄" ), ...
                    "The shortcode in the table must be expanded." )
                testCase.verifyFalse( contains( html, ":smile:" ), ...
                    "The table must not contain an unexpanded shortcode." )
            end

        end % tCmarkMexExpandsEmojiInTableWithLfAndCrLf

        function tCmarkMexPreservesEmojiInsideMultilineCodeSpan( testCase )

            markdown = strjoin( [ ...
                "`code span starts"; ...
                ":smile:"; ...
                "code span ends`" ], newline() );
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )

        end % tCmarkMexPreservesEmojiInsideMultilineCodeSpan

        function tCmarkMexPreservesEmojiInsideIndentedCode( testCase )

            html = string( docmaker.cmarkmd2html( "    :smile:" ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )
            testCase.verifyFalse( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInsideIndentedCode

        function tCmarkMexPreservesEmojiInTildeFenceInBlockquote( testCase )

            markdown = strjoin( [ ...
                "> ~~~matlab"; ...
                "> :smile:"; ...
                "> ~~~" ], newline() );
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )
            testCase.verifyFalse( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInTildeFenceInBlockquote

        function tCmarkMexPreservesEmojiInTildeFenceInList( testCase )

            markdown = strjoin( [ ...
                "- ~~~matlab"; ...
                "  :smile:"; ...
                "  ~~~" ], newline() );
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )
            testCase.verifyFalse( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInTildeFenceInList

        function tCmarkMexPreservesEscapedEmojiShortcode( testCase )

            markdown = string( char( 92 ) ) + ":smile:";
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )
            testCase.verifyFalse( contains( html, "😄" ) )

        end % tCmarkMexPreservesEscapedEmojiShortcode

        function tCmarkMexPreservesUnknownEmojiShortcode( testCase )

            html = string( docmaker.cmarkmd2html( ":not_a_real_emoji:" ) );

            testCase.verifyTrue( contains( html, ":not_a_real_emoji:" ) )

        end % tCmarkMexPreservesUnknownEmojiShortcode

        function tCmarkMexExpandsEmojiInsideHtmlText( testCase )

            markdown = "<span title="":smile:"">:smile:</span>";
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, "😄" ) )

        end % tCmarkMexExpandsEmojiInsideHtmlText

        function tCmarkMexPreservesEmojiInsideLinkDestination( testCase )

            html = string( docmaker.cmarkmd2html( ...
                "[link :smile:](path_(part):smile:)" ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )
            testCase.verifyTrue( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInsideLinkDestination

        function tCmarkMexPreservesEmojiInReferenceDestination( testCase )

            markdown = strjoin( [ ...
                "[link :smile:][id]"; ...
                ""; ...
                "[id]: https://example.com/:smile:" ], newline() );
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( ...
                html, 'href="https://example.com/:smile:"' ) )
            testCase.verifyTrue( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInReferenceDestination

        function tCmarkMexPreservesEmojiInBareUrl( testCase )

            html = string( docmaker.cmarkmd2html( ...
                "https://example.com/:smile:" ) );

            testCase.verifyTrue( contains( ...
                html, 'href="https://example.com/:smile"' ) )
            testCase.verifyTrue( contains( html, ":smile" ) )
            testCase.verifyFalse( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInBareUrl

        function tHostnameAcceptsDnsNames( testCase )

            hosts = [ ...
                "api.github.com"; ...
                "gitlab.com"; ...
                "localhost"; ...
                "GitLab-1.example.com" ];
            for ii = 1:numel( hosts )
                testCase.verifyTrue( docmaker.ishostname( hosts(ii) ), ...
                    "Expected a valid hostname: " + hosts(ii) )
            end

            label63 = string( repmat( 'a', 1, 63 ) );
            host253 = strjoin( [label63, label63, label63, ...
                string( repmat( 'b', 1, 61 ) )], "." );
            testCase.verifyTrue( docmaker.ishostname( host253 ) )

        end % tHostnameAcceptsDnsNames

        function tHostnameRejectsMalformedNames( testCase )

            hosts = [ ...
                ""; ...
                "bad..example"; ...
                "-bad.example"; ...
                "bad-.example"; ...
                "bad_name.example"; ...
                "https://gitlab.com"; ...
                "gitlab.com:443"; ...
                "gitlab.com/api"; ...
                "gitlab.example.com."; ...
                "127.0.0.1"; ...
                "2001:db8::1" ];
            for ii = 1:numel( hosts )
                testCase.verifyFalse( docmaker.ishostname( hosts(ii) ), ...
                    "Expected an invalid hostname: " + hosts(ii) )
            end

            label64 = string( repmat( 'a', 1, 64 ) );
            testCase.verifyFalse( docmaker.ishostname( label64 + ".com" ) )

            host254 = strjoin( [ ...
                string( repmat( 'a', 1, 63 ) ); ...
                string( repmat( 'b', 1, 63 ) ); ...
                string( repmat( 'c', 1, 63 ) ); ...
                string( repmat( 'd', 1, 62 ) ) ], "." );
            testCase.verifyFalse( docmaker.ishostname( host254 ) )

        end % tHostnameRejectsMalformedNames

        function tApiHostDefaults( testCase )

            repoFolder = fileparts( fileparts( mfilename( "fullpath" ) ) );
            configFolder = fullfile( repoFolder, "tbx", "docmaker", ...
                "+docmaker" );
            github = jsondecode( fileread( ...
                fullfile( configFolder, "github.json" ) ) );
            gitlab = jsondecode( fileread( ...
                fullfile( configFolder, "gitlab.json" ) ) );

            testCase.verifyEqual( ...
                string( github.hostname.default ), "api.github.com" )
            testCase.verifyEqual( ...
                string( gitlab.hostname.default ), "gitlab.com" )
            testCase.verifyEqual( ...
                string( github.hostname.from ), "DOCMAKER_GITHUB_HOSTNAME" )
            testCase.verifyEqual( ...
                string( gitlab.hostname.from ), "DOCMAKER_GITLAB_HOSTNAME" )
            testCase.verifyEqual( ...
                string( github.authentication.from ), "DOCMAKER_GITHUB_TOKEN" )
            testCase.verifyEqual( ...
                string( gitlab.authentication.from ), "DOCMAKER_GITLAB_TOKEN" )
            testCase.verifyFalse( isfield( github.hostname, "name" ) )
            testCase.verifyFalse( isfield( github.authentication, "name" ) )
            testCase.verifyFalse( isfield( gitlab.hostname, "name" ) )
            testCase.verifyFalse( isfield( gitlab.authentication, "name" ) )
            testCase.verifyFalse( isfield( github.authentication, "required" ) )
            testCase.verifyFalse( isfield( gitlab.authentication, "required" ) )
            testCase.verifyEqual( string( github.response.successStatus ), "OK" )
            testCase.verifyEqual( ...
                string( gitlab.response.successStatus ), "Created" )

        end % tApiHostDefaults

        function tMd2xmlDispatchesGithubToApiHelper( testCase )

            name = 'DOCMAKER_GITHUB_HOSTNAME';
            previous = getenv( name );
            testCase.addTeardown( @() setenv( name, previous ) )
            setenv( name, "https://api.github.com" )

            testCase.verifyError( ...
                @() docmaker.md2xml( "test", "Converter", "github" ), ...
                "docmaker:InvalidValue" )

        end % tMd2xmlDispatchesGithubToApiHelper

        function tMd2xmlDispatchesGitlabToApiHelper( testCase )

            name = 'DOCMAKER_GITLAB_HOSTNAME';
            previous = getenv( name );
            testCase.addTeardown( @() setenv( name, previous ) )
            setenv( name, "gitlab.com/api/v4" )

            testCase.verifyError( ...
                @() docmaker.md2xml( "test", "Converter", "gitlab" ), ...
                "docmaker:InvalidValue" )

        end % tMd2xmlDispatchesGitlabToApiHelper

        function tApiMd2HtmlRejectsInvalidService( testCase )

            testCase.verifyError( ...
                @() docmaker.apimd2html( "test", 42 ), ...
                "MATLAB:validators:mustBeMember" )
            testCase.verifyError( ...
                @() docmaker.apimd2html( "test", "unknown" ), ...
                "MATLAB:validators:mustBeMember" )

        end % tApiMd2HtmlRejectsInvalidService

        function tApiMd2HtmlRejectsInvalidHostname( testCase )

            name = 'DOCMAKER_GITHUB_HOSTNAME';
            previous = getenv( name );
            testCase.addTeardown( @() setenv( name, previous ) )
            setenv( name, "https://api.github.com" )

            testCase.verifyError( ...
                @() docmaker.apimd2html( "test", "github" ), ...
                "docmaker:InvalidValue" )

        end % tApiMd2HtmlRejectsInvalidHostname

        function tConvertsGitHubFlavoredMarkdown( testCase )

            markdown = strjoin( [ ...
                "# GFM"; ...
                ""; ...
                "| A | B |"; ...
                "| --- | --- |"; ...
                "| 1 | 2 |"; ...
                ""; ...
                "~~deleted~~"; ...
                ""; ...
                "- [ ] pending"; ...
                ""; ...
                "```matlab"; ...
                "x = magic( 5 )"; ...
                "```" ], newline );
            doc = docmaker.md2xml( markdown );

            testCase.verifyEqual( ...
                doc.getElementsByTagName( "table" ).getLength(), 1 )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "del" ).getLength(), 1 )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "input" ).getLength(), 1 )

            pre = doc.getElementsByTagName( "pre" ).item( 0 );
            testCase.verifyEqual( ...
                string( pre.getParentNode().getAttribute( "class" ) ), ...
                "highlight highlight-source-matlab" )
            testCase.verifyEqual( ...
                string( pre.TextContent ), "x = magic( 5 )" )

        end % tConvertsGitHubFlavoredMarkdown

        function tPreservesGitHubCodeHtml( testCase )

            html = strjoin( [ ...
                "<h1>GitHub</h1>"; ...
                "<div class=""highlight highlight-source-matlab"">" + ...
                "<pre>x <span class=""pl-k"">=</span> " + ...
                "<span class=""pl-c1"">1</span></pre></div>"; ...
                "<pre lang=""text""><code>y = 2" + newline() + ...
                "</code></pre>"; ...
                "<ul><li><input type=""checkbox"" disabled=""true"">task</li></ul>" ], ...
                newline() );
            doc = docmaker.html2xml( html );
            s = struct( "escapedDollarToken", "" );
            docmaker.githubpost( doc, s )

            testCase.verifyEqual( ...
                doc.getElementsByTagName( "h1" ).getLength(), 1 )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "input" ).getLength(), 1 )

            pres = doc.getElementsByTagName( "pre" );
            testCase.verifyTrue( docmaker.hasclass( ...
                pres.item( 0 ).getParentNode(), "highlight-source-matlab" ) )
            testCase.verifyFalse( docmaker.hasclass( ...
                pres.item( 1 ).getParentNode(), "highlight-source-matlab" ) )
            testCase.verifyEqual( ...
                string( doc.getElementsByTagName( "code" ).item( 0 ).TextContent ), ...
                "y = 2" + newline() )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "span" ).getLength(), 2 )

        end % tPreservesGitHubCodeHtml

        function tHtml2xmlClosesVoidTagsWithoutNormalizingCode( testCase )

            html = ...
                "<p>before<br>after<img src=""image.png""></p>" + ...
                "<pre><code class=""language-matlab"">x = 1&#10;</code></pre>";
            doc = docmaker.html2xml( html );

            pre = doc.getElementsByTagName( "pre" ).item( 0 );
            parent = pre.getParentNode();
            code = doc.getElementsByTagName( "code" ).item( 0 );
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "br" ).getLength(), 1 )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "img" ).getLength(), 1 )
            testCase.verifyFalse( ...
                docmaker.hasclass( parent, "highlight-source-matlab" ) )
            testCase.verifyTrue( endsWith( ...
                string( code.TextContent ), newline() ) )

        end % tHtml2xmlClosesVoidTagsWithoutNormalizingCode

        function tMd2xmlPreprocessesAndPostprocessesCmark( testCase )

            markdown = "literal \$5";
            doc = docmaker.md2xml( markdown, "MathMode", "typeset" );

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            testCase.verifyEqual( ...
                string( paragraph.TextContent ), "literal \$5" )

        end % tMd2xmlPreprocessesAndPostprocessesCmark

        function tNormalizesGitLabHtml( testCase )

            html = strjoin( [ ...
                "<p><a class=""no-attachment-icon"" href=""image.png""></a>" + ...
                "<img src=""data:image/gif;base64,abc"" " + ...
                "data-src=""image.png"" alt=""diagram"" " + ...
                "decoding=""async"" class=""lazy border""/></p>"; ...
                "<div class=""markdown-code-block"">" + ...
                "<pre class=""highlight language-matlab""><code>" + ...
                "x = 1</code></pre></div>" ], newline() );
            doc = docmaker.html2xml( html );
            docmaker.gitlabpost( doc, struct() )

            img = doc.getElementsByTagName( "img" ).item( 0 );
            testCase.verifyEqual( ...
                string( img.getAttribute( "src" ) ), "image.png" )
            testCase.verifyFalse( img.hasAttribute( "data-src" ) )
            testCase.verifyFalse( img.hasAttribute( "decoding" ) )
            testCase.verifyEqual( ...
                string( img.getAttribute( "class" ) ), "border" )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "a" ).getLength(), 0 )

            pre = doc.getElementsByTagName( "pre" ).item( 0 );
            codeBlock = pre.getParentNode();
            testCase.verifyTrue( ...
                docmaker.hasclass( codeBlock, "highlight" ) )
            testCase.verifyTrue( ...
                docmaker.hasclass( codeBlock, "highlight-source-matlab" ) )

        end % tNormalizesGitLabHtml

        function tRestoresGitLabMathForTypeset( testCase )

            html = ...
                "<p>Inline <span class=""js-render-math"" " + ...
                "data-math-style=""inline"">x_i</span> and display " + ...
                "<span class=""js-render-math"" " + ...
                "data-math-style=""display"">\frac{a_i}{b_j}</span></p>";
            doc = docmaker.html2xml( html );
            docmaker.gitlabpost( ...
                doc, struct(), "MathMode", "typeset" )

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            testCase.verifyEqual( string( paragraph.TextContent ), ...
                "Inline $x_i$ and display $$\frac{a_i}{b_j}$$" )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "span" ).getLength(), 0 )

        end % tRestoresGitLabMathForTypeset

        function tConvertsImageMarkdownFixture( testCase )

            testsFolder = fileparts( mfilename( "fullpath" ) );
            markdownFile = fullfile( testsFolder, "ImageTest.md" );
            markdown = string( fileread( markdownFile ) );
            doc = docmaker.md2xml( markdown );

            img = doc.getElementsByTagName( "img" ).item( 0 );
            testCase.verifyEqual( ...
                string( img.getAttribute( "src" ) ), "ImageTest.png" )
            testCase.verifyEqual( ...
                string( img.getAttribute( "alt" ) ), "Cluster State" )

        end % tConvertsImageMarkdownFixture

    end % methods ( Test )

    methods ( Access = private )

        function callCmarkMexWithTwoOutputs( ~ )

            [~, ~] = docmaker.cmarkmd2html( "test" );

        end % callCmarkMexWithTwoOutputs

    end % methods

end % classdef
