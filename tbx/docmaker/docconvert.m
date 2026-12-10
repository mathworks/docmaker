function varargout = docconvert( sMd, options )
%docconvert  Convert Markdown documents to HTML
%
%   docconvert(md) converts the Markdown document(s) md to HTML.  md can be
%   a char or string including wildcards, a cellstr or string array, or a
%   dir struct.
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
%   without typesetting.
%   "typeset" recognizes math and typesets it with KaTeX in the generated
%   HTML, using local scripts, stylesheets, and fonts.
%
%   docconvert(...,"Converter",c) selects the Markdown converter. Available
%   converters are "cmark" (default), "github", and "gitlab". GitHub and
%   GitLab conversion send Markdown to their APIs and require network
%   access.
%
%   [html, res] = docconvert(...) returns the names of the HTML document(s)
%   html and the resources folder res created.
%
%   See also: docindex, docrun, docdelete

%   Copyright 2020-2026 The MathWorks, Inc.

arguments ( Repeating )
    sMd
end

arguments
    options.Theme (1,1) string {mustBeMember( ...
        options.Theme, ["light","dark","auto"] )} = "auto"
    options.Stylesheets (1,:) string {mustBeFile}
    options.Scripts (1,:) string {mustBeFile}
    options.Root (1,1) string {mustBeFolder}
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"] )} = "off"
    options.Converter (1,1) string {mustBeMember( ...
        options.Converter, ["cmark", "github", "gitlab"] )} = "cmark"
    options.Interpreter (1,1) string {mustBeMember( ...
        options.Interpreter, ["none", "latex"] )} = "none" % legacy
end

% Legacy compatibility: Interpreter="latex" -> MathMode="typeset"
if options.Interpreter == "latex" && options.MathMode == "off"
    options.MathMode = "typeset";
end

% Initialize output
oFiles = strings( 0, 1 );

% Check documents
sMd = docmaker.dir( sMd{:} );
assert( all( docmaker.extensions( sMd ) == ".md" ), ...
    "docmaker:InvalidValue", ...
    "Markdown documents must all have extension .md." )
if isempty( sMd ), return, end

% Check root
pMd = reshape( {sMd.folder}, size( sMd ) );
if isfield( options, "Root" )
    sRoot = dir( options.Root );
    pRoot = sRoot(1).folder; % absolute path
    assert( isequal( docmaker.superfolder( pRoot, pMd{:} ), pRoot ), ...
        "docmaker:InvalidValue", ...
        "Markdown documents must be under folder %s.", pRoot )
else
    pRoot = docmaker.superfolder( pMd{:} );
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
sBaseCss = docmaker.dir( fullfile( pTem, [nGmd "matlaby.css" "copycode.css"] ) );
sMathCss = docmaker.dir( fullfile( pTem, "katex.min.css" ) );
if isfield( options, "Stylesheets" )
    sUserCss = docmaker.dir( options.Stylesheets );
    assert( all( docmaker.extensions( sUserCss ) == ".css" ), ...
        "docmaker:InvalidValue", ...
        "Stylesheets must all have extension .css." )
else
    sUserCss = docmaker.dir(); % empty
end

% Find scripts
sBaseJs = docmaker.dir( fullfile( pTem, "copycode.js" ) );
sMathJs = docmaker.dir( fullfile( pTem, ["katex.min.js", "katex-render.js"] ) );
if isfield( options, "Scripts" )
    sUserJs = docmaker.dir( options.Scripts );
    assert( all( docmaker.extensions( sUserJs ) == ".js" ), ...
        "docmaker:InvalidValue", ...
        "Scripts must all have extension .js." )
else
    sUserJs = docmaker.dir(); % empty
end

% Find other files
sBaseFiles = docmaker.dir( fullfile( pTem, "github-markdown-css.rights" ) );
sUserFiles = docmaker.dir(); % empty
sMathFiles = docmaker.dir( fullfile( pTem, "katex.rights" ) );
fMathFolder = fullfile( pTem, "fonts" );

% Copy stylesheets
copy( sBaseCss, pRez )
copy( sUserCss, pRez )

% Copy scripts
copy( sBaseJs, pRez )
copy( sUserJs, pRez )

% Copy other files
copy( sBaseFiles, pRez )
copy( sUserFiles, pRez )

% Publish
anyHasMath = false; % flag, initialize
writer = matlab.io.xml.dom.DOMWriter();
writer.Configuration.XMLDeclaration = false;
writer.Configuration.FormatPrettyPrint = false;
for ii = 1:numel( sMd ) % loop over files

    % Convert Markdown to XML
    fMd = fullfile( sMd(ii).folder, sMd(ii).name );
    [pMd, nMd, ~] = fileparts( fMd );
    fHtml = fullfile( pMd, nMd + ".html" );
    xml = docmaker.md2xml( fileread( fMd ), ...
        "MathMode", options.MathMode, "Converter", options.Converter );

    % Has typeset math?
    hasMath = options.MathMode == "typeset" && containsMath( xml );

    % Copy math resources, not more than once
    if hasMath && ~anyHasMath
        copy( sMathCss, pRez )
        copy( sMathJs, pRez )
        copy( sMathFiles, pRez )
        copyfile( fMathFolder, fullfile( pRez, "fonts" ) )
        fprintf( 1, "[+] %s\n", fullfile( pRez, "fonts" ) );
        anyHasMath = true; % not again
    end

    % Select resources for this page.
    if hasMath
        % User resources follow base and math resources.
        pageCss = docmaker.dir( sBaseCss, sMathCss, sUserCss );
        pageJs = docmaker.dir( sBaseJs, sMathJs, sUserJs );
    else
        pageCss = docmaker.dir( sBaseCss, sUserCss );
        pageJs = docmaker.dir( sBaseJs, sUserJs );
    end

    % Write XML to file
    doc = convert( xml, fMd, pRez, pageCss, pageJs );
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

function tf = containsMath( xml )
%containsMath  Test for structured math in XML document
%
%   tf = containsMath(xml) returns true if the XML document xml contains
%   an element with class "math" and attribute "data-math-style", as
%   selected by the KaTeX adapter.

tf = false;
elements = docmaker.list2array( xml.getElementsByTagName( "*" ) );
for ii = 1:numel( elements )
    if elements(ii).hasAttribute( "data-math-style" ) && ...
            docmaker.hasclass( elements(ii), "math" )
        tf = true;
        return
    end
end

end % containsMath

function doc = convert( xml, fMd, pRez, sCss, sJs )
%convert  Convert Markdown document to HTML with stylesheets and scripts
%
%   convert(xml,md,res,css,js) assembles converted XML into an HTML document.
%   css and js are dir structs for resources copied to the folder res,
%   included with paths relative to md.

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
for ii = 1:numel( sCss )
    rCss = relpath( pMd, fullfile( pRez, sCss(ii).name ) );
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
for ii = 1:numel( sJs )
    rJs = relpath( pMd, fullfile( pRez, sJs(ii).name ) );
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

% Canonicalize
assert( isfolder( d ), "docmaker:NotFound", "Folder ""%s"" not found.", d )
sd = dir( d );
pd = string( sd(1).folder ); % first entry is "."
assert( isfile( f ), "docmaker:NotFound", "File ""%s"" not found.", f )
sf = dir( f );
pf = string( sf(1).folder ); % single matching entry
nf = string( sf(1).name ); % single matching entry

% Find common ancestor folder
ps = docmaker.superfolder( pd, pf );
if isequal( ps, [] )
    r = fullfile( pf, nf ); % absolute
else
    tp = split( pd, filesep );
    tf = split( pf, filesep );
    ts = split( ps, filesep );
    up = repmat( "..", numel( tp ) - numel( ts ), 1 ); % go up
    dn = tf(numel( ts )+1:end,:); % then down
    r = fullfile( join( up, filesep ), join( dn, filesep ), nf );
end

% Return matching datatype
if ischar( d ) && ischar( f ), r = char( r ); end

end % relpath

function copy( sFiles, folder )
%copy  Copy files to folder
%
%   copy(sFiles,folder) copies the files in the dir struct sFiles to the
%   destination folder, reporting each copied file. An empty sFiles copies
%   nothing.

for ii = 1:numel( sFiles )
    copyfile( fullfile( sFiles(ii).folder, sFiles(ii).name ), folder )
    fprintf( 1, "[+] %s\n", fullfile( folder, sFiles(ii).name ) );
end

end % copy
