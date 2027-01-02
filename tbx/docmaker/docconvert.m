function varargout = docconvert( md, options )
%docconvert  Convert Markdown documents to HTML
%
%   docconvert(md) converts the Markdown document(s) md to HTML. Specify md
%   as one or more strings containing absolute or relative paths, which may
%   include wildcards. Each file's stored extension must be .md.
%
%   Multiple documents can also be specified as docconvert(md1,md2,...).
%
%   If the stored spelling of a Markdown path cannot be verified,
%   docconvert issues the warning docmaker:UnverifiedPath and continues.
%
%   docconvert(...,"Root",r) publishes to the root folder r, placing
%   stylesheets and scripts in the subfolder "resources". The root folder
%   must be a common ancestor of the Markdown documents. If not specified,
%   the root folder is the lowest common ancestor.
%
%   docconvert(...,"Theme",t) sets the theme t. Available themes are
%   "light", "dark", and "auto" (responsive, default).
%
%   docconvert(...,"MathMode",m) selects how mathematical expressions in
%   Markdown are handled. "off" (default) treats them as ordinary Markdown.
%   "plain" recognizes math and preserves its source as visible text
%   without typesetting. "typeset" recognizes math and typesets it with
%   KaTeX in the generated HTML, using local scripts, stylesheets, and
%   fonts.
%
%   docconvert(...,"Syntax",sh) controls syntax highlighting. "on"
%   (default) highlights fenced code according to its language tag.
%   "off" displays plain code.
%
%   docconvert(...,"Stylesheets",css) includes the stylesheet(s) css.
%
%   docconvert(...,"Scripts",js) includes the script(s) js. Scripts are
%   included at the end of the body in the order specified to ensure that
%   the HTML content is loaded and rendered before the scripts run.
%
%   Stylesheet and script paths can include wildcards. Patterns with no
%   matches contribute no files.
%
%   [html, res] = docconvert(...) returns the names of the HTML document(s)
%   html and the resources folder res created.
%
%   See also: docindex, docrun, docdelete

%   Copyright 2020-2026 The MathWorks, Inc.

arguments ( Repeating )
    md (1,:) string
end

arguments
    options.Theme (1,1) string {mustBeMember( ...
        options.Theme, ["light","dark","auto"] )} = "auto"
    options.Stylesheets (1,:) string
    options.Scripts (1,:) string
    options.Root (1,1) string {mustBeFolder}
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"] )} = "off"
    options.Syntax (1,1) matlab.lang.OnOffSwitchState = "on"
end

% Check documents
tMd = docmaker.dir( md{:} );
if any( ~tMd.ok )
    warning( "docmaker:UnverifiedPath", ...
        "Cannot verify stored path(s):\n    %s", ...
        strjoin( tMd.file(~tMd.ok), newline + "    " ) )
end
ok = tMd.extension == ".md" & ~tMd.isdir;
if any( ~ok )
    error( "docmaker:InvalidValue", ...
        "Markdown documents must have a stored .md extension:\n    %s", ...
        strjoin( tMd.file(~ok), newline + "    " ) )
end

% Handle degenerate case
if height( tMd ) == 0
    if nargout > 0
        varargout = {strings( 0, 1 ), ""};
    end
    return
end

% Check root
if isfield( options, "Root" ) % specified
    pRoot = docmaker.abspath( options.Root );
    assert( docmaker.superfolder( pRoot, tMd.folder ) == pRoot, ...
        "docmaker:InvalidValue", ...
        "Markdown documents must be under folder %s.", pRoot )
else % inferred
    pRoot = docmaker.superfolder( tMd.folder );
    assert( pRoot ~= "", ... % common
        "docmaker:InvalidValue", ...
        "Markdown documents must be under a common folder." )
end

% Check for duplicate HTML destinations
fHtml = fullfile( tMd.folder, tMd.name + ".html" );
[n, ufHtml] = groupcounts( fHtml );
if any( n > 1 )
    error( "docmaker:InvalidValue", ...
        "Conflicting HTML destination(s):\n    %s", ...
        strjoin( ufHtml(n > 1), newline + "    " ) )
end

% Keep exact destinations in place and replace only case aliases.
existing = isfile( fHtml ) & ~contains( fHtml, ["*", "?"] );
clashes = false( size( fHtml ) );
if any( existing )
    destinations = fHtml(existing);
    [stored, ok] = docmaker.abspath( destinations );
    if any( ~ok )
        error( "docmaker:OperationFailed", ...
            "Cannot verify existing HTML path(s):\n    %s", ...
            strjoin( destinations(~ok), newline + "    " ) )
    end
    clashes(existing) = stored ~= destinations;
end

% Folders
pTem = fullfile( fileparts( mfilename( "fullpath" ) ), "resources" );
pRez = fullfile( pRoot, "resources" );

% Find stylesheets
switch options.Theme
    case "light"
        nGmdCss = "github-markdown-light.css";
        nSynCss = "github.min.css";
        mSynCss = "";
    case "dark"
        nGmdCss = "github-markdown-dark.css";
        nSynCss = "github-dark.min.css";
        mSynCss = "";
    case "auto"
        nGmdCss = "github-markdown.css";
        nSynCss = ["github.min.css"; "github-dark.min.css"];
        mSynCss = [""; "(prefers-color-scheme: dark)"];
end
fBaseCss = fullfile( pTem, [nGmdCss; "matlaby.css"; "copycode.css"] );
fMathCss = fullfile( pTem, "katex.min.css" );
fSynCss = fullfile( pTem, nSynCss );
if isfield( options, "Stylesheets" )
    tUserCss = docmaker.dir( options.Stylesheets );
    assert( all( lower( tUserCss.extension ) == ".css" & ~tUserCss.isdir ), ...
        "docmaker:InvalidValue", ...
        "Stylesheets must all be .css files." )
    fUserCss = tUserCss.file;
else
    fUserCss = strings( 0, 1 ); % empty
end

% Find scripts
fBaseJs = fullfile( pTem, "copycode.js" );
fMathJs = fullfile( pTem, ["katex.min.js"; "katex-render.js"] );
fSynJs = fullfile( pTem, ["highlight.min.js"; "matlab.min.js"; "highlight-render.js"] );
if isfield( options, "Scripts" )
    tUserJs = docmaker.dir( options.Scripts );
    assert( all( lower( tUserJs.extension ) == ".js" & ~tUserJs.isdir ), ...
        "docmaker:InvalidValue", ...
        "Scripts must all be .js files." )
    fUserJs = tUserJs.file;
else
    fUserJs = strings( 0, 1 ); % empty
end

% Find fonts
tMathFont = docmaker.dir( fullfile( pTem, "fonts", "*" ) );
fMathFont = tMathFont.file(~tMathFont.isdir);

% Find other files
fBaseRights = fullfile( pTem, ["github-markdown-css.rights"; "octicons.rights"] );
fMathRights = fullfile( pTem, "katex.rights" );
fSynRights = fullfile( pTem, "highlightjs.rights" );

% Create resources folder
if ~isfolder( pRez )
    mkdir( pRez )
end

% Copy stylesheets
copyfiles( fBaseCss, pRez )
copyfiles( fUserCss, pRez )

% Copy scripts
copyfiles( fBaseJs, pRez )
copyfiles( fUserJs, pRez )

% Copy other files
copyfiles( fBaseRights, pRez )

% Publish
anyHasMath = false; % flag, initialize
anyHasCode = false; % flag, initialize
writer = matlab.io.xml.dom.DOMWriter();
writer.Configuration.XMLDeclaration = false;
writer.Configuration.FormatPrettyPrint = false;
for ii = 1:height( tMd ) % loop over files

    % Convert Markdown to XML
    xml = docmaker.md2xml( fileread( tMd.file(ii) ), ...
        "MathMode", options.MathMode );

    % Find page features in the converted document
    hasMath = options.MathMode == "typeset" && containsMath( xml );
    hasCode = options.Syntax == true && containsCode( xml );

    % Copy math resources, but only once
    if hasMath && ~anyHasMath
        copyfiles( fMathCss, pRez )
        copyfiles( fMathJs, pRez )
        copyfiles( fMathRights, pRez )
        pRezFont = fullfile( pRez, "fonts" );
        if ~isfolder( pRezFont ), mkdir( pRezFont ), end
        copyfiles( fMathFont, pRezFont )
        anyHasMath = true; % not again
    end

    if hasCode && ~anyHasCode
        copyfiles( fSynCss, pRez )
        copyfiles( fSynJs, pRez )
        copyfiles( fSynRights, pRez )
        anyHasCode = true;
    end

    % Select resources for this page
    fCss = fBaseCss;
    mCss = strings( size( fBaseCss ) );
    fJs = fBaseJs;
    if hasMath
        fCss = [fCss; fMathCss];
        mCss = [mCss; strings( size( fMathCss ) )];
        fJs = [fJs; fMathJs];
    end
    if hasCode
        fCss = [fCss; fSynCss];
        mCss = [mCss; mSynCss];
        fJs = [fJs; fSynJs];
    end
    fCss = [fCss; fUserCss];
    mCss = [mCss; strings( size( fUserCss ) )];
    fJs = [fJs; fUserJs];

    % Write XML to file
    rRez = relpath( tMd.folder(ii), pRez );
    doc = convert( xml, rRez, fCss, mCss, fJs );
    if clashes(ii) && isfile( fHtml(ii) )
        delete( fHtml(ii) )
        assert( ~isfile( fHtml(ii) ), "docmaker:OperationFailed", ...
            "Cannot delete existing HTML file ""%s"".", fHtml(ii) )
    end
    writer.writeToFile( doc, fHtml(ii), "utf-8" )
    fprintf( 1, "[+] %s\n", fHtml(ii) );

end

% Remove the read-only attribute after all resources have been copied
% (required from R2026b)
if isunix()
    fileattrib( pRez, "+w", "a", "s" ); %#ok<*FILEATTRIB>
else
    fileattrib( pRez, "+w", "", "s" );
end % if

% Return output
if nargout > 0
    varargout = {fHtml, pRez};
end

end % docconvert

function tf = containsMath( xml )
%containsMath  Test for structured math in XML document
%
%   tf = containsMath(xml) returns true if the XML document xml contains
%   an element with class "math" and attribute "data-math-style", as
%   selected by the KaTeX adapter.

tf = false; % initialize
nodes = xml.getElementsByTagName( "*" );
for ii = 1:nodes.Length
    element = nodes.node( ii );
    if element.hasAttribute( "data-math-style" ) && ...
            docmaker.hasclass( element, "math" )
        tf = true; % found
        return % stop looking
    end
end

end % containsMath

function tf = containsCode( xml )
%containsCode  Test for fenced code blocks with language tags
%
%   tf = containsCode(xml) returns true if the XML document xml contains
%   a "code" element with a "pre" parent and a class token that starts
%   with "language-" followed by a nonempty tag.

tf = false;
codes = xml.getElementsByTagName( "code" );
for ii = 1:codes.Length
    code = codes.node( ii );
    pre = code.getParentNode();
    if pre.getNodeName() ~= "pre" || ~code.hasAttribute( "class" )
        continue
    end
    if ~isempty( regexp( code.getAttribute( "class" ), '(?:^|\s)language-\S+', 'once' ) )
        tf = true;
        return
    end
end

end % containsCode

function doc = convert( xml, rRez, fCss, mCss, fJs )
%convert  Convert Markdown document to HTML with stylesheets and scripts
%
%   doc = convert(xml,res,css,m,js) assembles an HTML document from xml.
%   css and js are source paths to the resources copied to res, the path to
%   the resources folder relative to the Markdown document. m contains the
%   CSS media queries, with empty strings for stylesheets without a query.

% Replace Markdown links
docmaker.replacelinks( xml, ".md", ".html" )

% Create document
doc = matlab.io.xml.dom.Document( "html", "html", "", "" );
root = getDocumentElement( doc );

% Add header
head = createElement( doc, "head" );
appendChild( root, head );

% Add generator
persistent DOCMAKER_VER % cache
if isempty( DOCMAKER_VER ), DOCMAKER_VER = ver( "docmaker" ); end
generator = createElement( doc, "meta" );
generator.setAttribute( "name", "generator" );
generator.setAttribute( "content", "MATLAB " + matlabRelease().Release + ...
    " with " + DOCMAKER_VER(1).Name + " " + DOCMAKER_VER(1).Version );
appendChild( head, generator );

% Add charset
charset = createElement( doc, "meta" );
charset.setAttribute( "charset", "utf-8" );
appendChild( head, charset );

% Add title
h1 = xml.getElementsByTagName( "h1" );
if h1.Length > 0
    title = doc.createElement( "title" );
    head.appendChild( title );
    heading = h1.node( 1 );
    titleText = doc.createTextNode( docmaker.removeemojis( heading.TextContent ) );
    title.appendChild( titleText );
end

% Add stylesheets
[~, nCss, eCss] = fileparts( fCss );
for ii = 1:numel( fCss )
    rCss = fullfile( rRez, nCss(ii) + eCss(ii) );
    rCss = strrep( rCss, filesep, "/" );
    link = createElement( doc, "link" );
    link.setAttribute( "rel", "stylesheet" );
    link.setAttribute( "href", rCss );
    if mCss(ii) ~= ""
        link.setAttribute( "media", mCss(ii) );
    end
    appendChild( head, link );
end

% Add body
body = createElement( doc, "body" );
body.setAttribute( "class", "markdown-body" )
appendChild( root, body );

% Add main
main = createElement( doc, "main" );
main.setAttribute( "class", "markdown-body" ) % for embedding in <template>
appendChild( body, main );

% Add converted Markdown
div = importNode( doc, getDocumentElement( xml ), true );
appendChild( main, div );

% Remove permalinks (anchors with attribute "aria-label" starting with
% "Permalink: ")
anchors = docmaker.list2array( doc.getElementsByTagName( "a" ) );
for ii = 1:numel( anchors )
    anchor = anchors(ii);
    if anchor.hasAttribute( "aria-label" ) && startsWith( ...
            anchor.getAttribute( "aria-label" ), "Permalink: " )
        anchor.getParentNode().removeChild( anchor );
    end
end

% Add scripts
[~, nJs, eJs] = fileparts( fJs );
for ii = 1:numel( fJs )
    rJs = fullfile( rRez, nJs(ii) + eJs(ii) );
    rJs = strrep( rJs, filesep, "/" );
    script = createElement( doc, "script" );
    script.setAttribute( "src", rJs );
    script.TextContent = "//"; % comment, not empty
    appendChild( body, script );
end

end % convert

function r = relpath( pF, pT )
%relpath  Relative path between folders
%
%   r = relpath(pF,pT) returns the relative path from pF to pT.
%   Specify existing folders as absolute paths in their stored spelling.
%   If the folders have no common ancestor, r is pT.

pS = docmaker.superfolder( pF, pT );
if pS == ""
    r = pT;
else
    r = ""; % initialize

    while pT ~= pS % walk down from ancestor
        [p, n, e] = fileparts( pT );
        assert( p ~= pT, "docmaker:OperationFailed", ...
            "Path walk stalled at ""%s"" before reaching ""%s"".", pT, pS )
        r = fullfile( n + e, r );
        pT = p;
    end
    while pF ~= pS % walk up to ancestor
        p = fileparts( pF );
        assert( p ~= pF, "docmaker:OperationFailed", ...
            "Path walk stalled at ""%s"" before reaching ""%s"".", pF, pS )
        r = fullfile( "..", r );
        pF = p;
    end
end

end % relpath

function copyfiles( f, p )
%copyfiles  Copy files to folder
%
%   copyfiles(f,p) copies the files in f to the existing folder p and
%   reports each copy. Specify f as a column of file path strings.

arguments
    f (:,1) string {mustBeFile}
    p (1,1) string {mustBeFolder}
end

[~, n, e] = fileparts( f );
for ii = 1:numel( f )
    copyfile( f(ii), p )
    fprintf( 1, "[+] %s\n", fullfile( p, n(ii) + e(ii) ) );
end

end % copyfiles
