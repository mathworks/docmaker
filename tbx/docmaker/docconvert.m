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
    options.Stylesheets (1,:) string {mustBeFile}
    options.Scripts (1,:) string {mustBeFile}
    options.Root (1,1) string {mustBeFolder}
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"] )} = "off"
end

% Initialize output
oFiles = strings( 0, 1 );

% Check documents
md = [strings(1,0), md{:}];
[fMd, pMd, nMd, eMd] = findFiles( md );
assert( all( eMd == ".md" ), ...
    "docmaker:InvalidValue", ...
    "Markdown documents must all have extension .md." )
if isempty( fMd ), return, end

% Check root
if isfield( options, "Root" ) % specified
    [~, aRoot] = fileattrib( options.Root );
    pRoot = string( aRoot.Name ); % absolute path
    assert( docmaker.superfolder( pRoot, pMd ) == pRoot, ...
        "docmaker:InvalidValue", ...
        "Markdown documents must be under folder %s.", pRoot )
else % inferred
    pRoot = docmaker.superfolder( pMd );
    assert( pRoot ~= "", ...
        "docmaker:InvalidValue", ...
        "Markdown documents must be under a common folder." )
end

% Folders
pTem = fullfile( fileparts( mfilename( 'fullpath' ) ), 'resources' );
pRez = fullfile( pRoot, 'resources' );
if ~isfolder( pRez ), mkdir( pRez ), end

% Find stylesheets
switch options.Theme
    case "auto"
        nGmd = "github-markdown.css";
    otherwise
        nGmd = "github-markdown-" + options.Theme + ".css";
end
fBaseCss = findFiles( fullfile( pTem, [nGmd "matlaby.css" "copycode.css"] ) );
fMathCss = findFiles( fullfile( pTem, "katex.min.css" ) );
if isfield( options, "Stylesheets" )
    [fUserCss, ~, ~, eUserCss] = findFiles( options.Stylesheets );
    assert( all( eUserCss == ".css" ), ...
        "docmaker:InvalidValue", ...
        "Stylesheets must all have extension .css." )
else
    fUserCss = strings( 1, 0 );
end

% Find scripts
fBaseJs = findFiles( fullfile( pTem, "copycode.js" ) );
fMathJs = findFiles( fullfile( pTem, ["katex.min.js", "katex-render.js"] ) );
if isfield( options, "Scripts" )
    [fUserJs, ~, ~, eUserJs] = findFiles( options.Scripts );
    assert( all( eUserJs == ".js" ), ...
        "docmaker:InvalidValue", ...
        "Scripts must all have extension .js." )
else
    fUserJs = strings( 1, 0 );
end

% Find other files
fBaseFiles = findFiles( fullfile( pTem, "github-markdown-css.rights" ) );
fMathFiles = findFiles( fullfile( pTem, "katex.rights" ) );
fMathFolder = fullfile( pTem, "fonts" );

% Copy stylesheets
copy( fBaseCss, pRez )
copy( fUserCss, pRez )

% Copy scripts
copy( fBaseJs, pRez )
copy( fUserJs, pRez )

% Copy other files
copy( fBaseFiles, pRez )

% Publish
anyHasMath = false; % flag, initialize
writer = matlab.io.xml.dom.DOMWriter();
writer.Configuration.XMLDeclaration = false;
writer.Configuration.FormatPrettyPrint = false;
for ii = 1:numel( fMd ) % loop over files

    % Convert Markdown to XML
    fHtml = fullfile( pMd(ii), nMd(ii) + ".html" );
    xml = docmaker.md2xml( fileread( fMd(ii) ), ...
        "MathMode", options.MathMode );

    % Has typeset math?
    hasMath = options.MathMode == "typeset" && containsMath( xml );

    % Copy math resources, not more than once
    if hasMath && ~anyHasMath
        copy( fMathCss, pRez )
        copy( fMathJs, pRez )
        copy( fMathFiles, pRez )
        copyfile( fMathFolder, fullfile( pRez, "fonts" ) )
        fprintf( 1, "[+] %s\n", fullfile( pRez, "fonts" ) );
        anyHasMath = true; % not again
    end

    % Select resources for this page.
    if hasMath
        % User resources follow base and math resources.
        pageCss = unique( [fBaseCss, fMathCss, fUserCss], "stable" );
        pageJs = unique( [fBaseJs, fMathJs, fUserJs], "stable" );
    else
        pageCss = unique( [fBaseCss, fUserCss], "stable" );
        pageJs = unique( [fBaseJs, fUserJs], "stable" );
    end

    % Write XML to file
    doc = convert( xml, pMd(ii), pRez, pageCss, pageJs );
    writer.writeToFile( doc, fHtml, "utf-8" )
    fprintf( 1, "[+] %s\n", fHtml );
    oFiles(end+1,:) = fHtml; %#ok<AGROW> % collect output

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
    varargout = {oFiles, pRez};
end

end % docconvert

function [f, p, n, e] = findFiles( paths )
%findFiles  Resolve paths to file names
%
%   [f,p,n,e] = findFiles(paths) returns the absolute paths f to the matches,
%   their folders p, base names n, and extensions e, as row string arrays.

s = docmaker.dir( paths );
f = reshape( fullfile( string({s.folder}), string({s.name}) ), 1, [] );
[p, n, e] = fileparts( f );

end % findFiles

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

function doc = convert( xml, pMd, pRez, fCss, fJs )
%convert  Convert Markdown document to HTML with stylesheets and scripts
%
%   convert(xml,md,res,css,js) assembles an HTML document from xml. The CSS
%   and JS source paths css and js identify resources copied to the folder
%   res and linked relative to the Markdown folder md.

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

function copy( fFiles, folder )
%copy  Copy files to folder
%
%   copy(fFiles,folder) copies the files at the paths fFiles to the
%   destination folder and reports each copied file.

[~, n, e] = fileparts( fFiles );
for ii = 1:numel( fFiles )
    copyfile( fFiles(ii), folder )
    fprintf( 1, "[+] %s\n", fullfile( folder, n(ii) + e(ii) ) );
end

end % copy
