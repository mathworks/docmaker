function varargout = docconvert( md, options )
%docconvert  Convert Markdown documents to HTML
%
%   docconvert(md) converts the Markdown document(s) md to HTML. Specify md
%   as one or more strings containing absolute or relative paths, which may
%   include wildcards.
%
%   Multiple documents can also be specified as docconvert(md1,md2,...).
%
%   docconvert(...,"Theme",t) sets the theme t.  Available themes are
%   "light", "dark", and "auto" (responsive, default).
%
%   docconvert(...,"Stylesheets",css) includes the stylesheet(s) css.
%
%   docconvert(...,"Scripts",js) includes the script(s) js.  Scripts are
%   included at the end of the body in the order specified to ensure that
%   the HTML content is loaded and rendered before the scripts run.
%
%   Stylesheet and script paths can include wildcards. Patterns with no
%   matches contribute no files.
%
%   docconvert(...,"Root",r) publishes to the root folder r, placing
%   stylesheets and scripts in the subfolder "resources".  The root folder
%   must be a common ancestor of the Markdown documents.  If not specified,
%   the root folder is the lowest common ancestor.
%
%   docconvert(...,"MathMode",m) selects how mathematical expressions in
%   Markdown are handled. "off" (default) treats them as ordinary Markdown.
%   "plain" recognizes math and preserves its source as visible text
%   without typesetting. "typeset" recognizes math and typesets it with
%   KaTeX in the generated HTML, using local scripts, stylesheets, and
%   fonts.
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
end

% Combine inputs
md = reshape( [strings(1,0), md{:}], [], 1 );

% Find documents
sMd = docmaker.dir( md );

% Handle degenerate case
if isempty( sMd )
    if nargout > 0
        varargout = {strings( 0, 1 ), ""};
    end
    return
end

% Check documents
fMd = fullfile( {sMd.folder}, {sMd.name} ); % recompose
fMd = string( reshape( fMd, [], 1 ) ); % normalize
[pMd, nMd, eMd] = fileparts( fMd ); % decompose
xMd = reshape( [sMd.isdir], [], 1 ); % folder
assert( all( eMd == ".md" & xMd == false ), ... % check
    "docmaker:InvalidValue", ...
    "Markdown documents must all be .md files." )

% Check root
if isfield( options, "Root" ) % specified
    [~, aRoot] = fileattrib( options.Root );
    pRoot = string( aRoot.Name ); % absolute path
    assert( docmaker.superfolder( pRoot, pMd ) == pRoot, ... % under
        "docmaker:InvalidValue", ...
        "Markdown documents must be under folder %s.", pRoot )
else % inferred
    pRoot = docmaker.superfolder( pMd );
    assert( pRoot ~= "", ... % common
        "docmaker:InvalidValue", ...
        "Markdown documents must be under a common folder." )
end

% Folders
pTem = fullfile( fileparts( mfilename( "fullpath" ) ), "resources" );
pRez = fullfile( pRoot, "resources" );

% Find stylesheets
switch options.Theme
    case "auto"
        nGmd = "github-markdown.css";
    otherwise
        nGmd = "github-markdown-" + options.Theme + ".css";
end
fBaseCss = fullfile( pTem, [nGmd; "matlaby.css"; "copycode.css"] );
fMathCss = fullfile( pTem, "katex.min.css" );
if isfield( options, "Stylesheets" )
    sUserCss = docmaker.dir( options.Stylesheets ); % find
    fUserCss = fullfile( {sUserCss.folder}, {sUserCss.name} ); % recompose
    fUserCss = string( reshape( fUserCss, [], 1 ) ); % normalize
    [~, ~, eUserCss] = fileparts( fUserCss ); % decompose
    xUserCss = reshape( [sUserCss.isdir], [], 1 ); % folder
    assert( all( eUserCss == ".css" & xUserCss == false ), ... % check
        "docmaker:InvalidValue", ...
        "Stylesheets must all be .css files." )
else
    fUserCss = strings( 0, 1 ); % empty
end

% Find scripts
fBaseJs = fullfile( pTem, "copycode.js" );
fMathJs = fullfile( pTem, ["katex.min.js"; "katex-render.js"] );
if isfield( options, "Scripts" )
    sUserJs = docmaker.dir( options.Scripts ); % find
    fUserJs = fullfile( {sUserJs.folder}, {sUserJs.name} ); % recompose
    fUserJs = string( reshape( fUserJs, [], 1 ) ); % normalize
    [~, ~, eUserJs] = fileparts( fUserJs ); % decompose
    xUserJs = reshape( [sUserJs.isdir], [], 1 ); % folder
    assert( all( eUserJs == ".js" & xUserJs == false ), ...
        "docmaker:InvalidValue", ...
        "Scripts must all be .js files." )
else
    fUserJs = strings( 0, 1 ); % empty
end

% Find fonts
sMathFont = dir( fullfile( pTem, "fonts" ) );
sMathFont([sMathFont.isdir]) = []; % remove folders
fMathFont = fullfile( {sMathFont.folder}, {sMathFont.name} ); % recompose
fMathFont = string( reshape( fMathFont, [], 1 ) ); % normalize

% Find other files
fBaseRights = fullfile( pTem, "github-markdown-css.rights" );
fMathRights = fullfile( pTem, "katex.rights" );

% Create resources folder
if ~isfolder( pRez ), mkdir( pRez ), end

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
writer = matlab.io.xml.dom.DOMWriter();
writer.Configuration.XMLDeclaration = false;
writer.Configuration.FormatPrettyPrint = false;
fHtml = fullfile( pMd, nMd + ".html" );
for ii = 1:numel( sMd ) % loop over files

    % Convert Markdown to XML
    xml = docmaker.md2xml( fileread( fMd(ii) ), ...
        "MathMode", options.MathMode );

    % Has typeset math?
    hasMath = options.MathMode == "typeset" && containsMath( xml );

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

    % Select resources for this page
    if hasMath
        fCss = [fBaseCss; fMathCss; fUserCss];
        fJs = [fBaseJs; fMathJs; fUserJs];
    else
        fCss = [fBaseCss; fUserCss];
        fJs = [fBaseJs; fUserJs];
    end
    fCss = unique( fCss, "stable" );
    fJs = unique( fJs, "stable" );

    % Write XML to file
    doc = convert( xml, fMd(ii), pRez, fCss, fJs );
    writer.writeToFile( doc, fHtml(ii), "utf-8" )
    fprintf( 1, "[+] %s\n", fHtml(ii) );

end

% Remove the read-only attribute after all resources have been copied
% (required from R2026b).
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

function doc = convert( xml, fMd, pRez, fCss, fJs )
%convert  Convert Markdown document to HTML with stylesheets and scripts
%
%   doc = convert(xml,md,res,css,js) assembles an HTML document from xml.
%   css and js are source paths to resources copied to res. The links to
%   these copies are relative to the folder containing md.

pMd = fileparts( fMd );

% Replace Markdown links
docmaker.replacelinks( xml, ".md", ".html" )

% Create document
doc = matlab.io.xml.dom.Document( "html", "html", "", "" );
root = getDocumentElement( doc );

% Add header
head = createElement( doc, "head" );
appendChild( root, head );

% Add generator
generator = createElement( doc, "meta" );
v = ver( "docmaker" );
generator.setAttribute( "name", "generator" );
generator.setAttribute( "content", "MATLAB " + matlabRelease().Release + ...
    " with " + v(1).Name + " " + v(1).Version );
appendChild( head, generator );

% Add charset
charset = createElement( doc, "meta" );
charset.setAttribute( "charset", "utf-8" );
appendChild( head, charset );

% Add title
h1 = docmaker.list2array( getElementsByTagName( xml, "h1" ) );
if ~isempty( h1 )
    title = doc.createElement( "title" );
    head.appendChild( title );
    titleText = doc.createTextNode( docmaker.removeemojis( h1(1).TextContent ) );
    title.appendChild( titleText );
end

% Add stylesheets
[~, nCss, eCss] = fileparts( fCss );
for ii = 1:numel( fCss )
    rCss = relpath( pMd, fullfile( pRez, nCss(ii) + eCss(ii) ) );
    rCss = strrep( rCss, filesep, "/" );
    link = createElement( doc, "link" );
    link.setAttribute( "rel", "stylesheet" );
    link.setAttribute( "href", rCss );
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
    rJs = relpath( pMd, fullfile( pRez, nJs(ii) + eJs(ii) ) );
    rJs = strrep( rJs, filesep, "/" );
    script = createElement( doc, "script" );
    script.setAttribute( "src", rJs );
    script.TextContent = "//"; % comment, not empty
    appendChild( body, script );
end

end % convert

function r = relpath( d, f )
%relpath  Relative path from folder to file
%
%   r = relpath(d,f) returns the relative path r from the folder d to the
%   file f.  The folder and file must exist, and can be specified as
%   absolute or relative (with respect to the current folder) paths.
%   The output r is a string.

arguments
    d (1,1) string {mustBeFolder}
    f (1,1) string {mustBeFile}
end

% Resolve absolute paths
[~, ad] = fileattrib( d );
pd = string( ad.Name );
[~, af] = fileattrib( f );
[pf, nf, ef] = fileparts( string( af.Name ) );

% Form relative path
ps = docmaker.superfolder( pd, pf ); % common ancestor
if ps == ""
    r = fullfile( pf, nf + ef ); % absolute
else
    r = nf + ef; % start from name + extension
    while pf ~= ps % walk down from ancestor
        [pf, nf, ef] = fileparts( pf );
        r = fullfile( nf + ef, r );
    end
    while pd ~= ps % walk up to ancestor
        pd = fileparts( pd );
        r = fullfile( "..", r );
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
