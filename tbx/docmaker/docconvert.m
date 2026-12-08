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
%   docconvert(...,"MathMode",m) selects how mathematical notation is
%   handled. Available modes are "off" (default), "plain", and "typeset".
%   "off" treats the input as ordinary Markdown, "plain" preserves math
%   source without typesetting, and "typeset" renders math in the generated
%   HTML using KaTeX with local scripts, stylesheets, and fonts.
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

% Include math scripts if math typesetting is requested
switch options.MathMode
    case "typeset"
        mathScripts = fullfile( fileparts( mfilename( "fullpath" ) ), ...
            "resources", ...
            ["katex.min.js", "katex-render.js"] );
        if ~isfield( options, "Scripts" )
            options.Scripts = mathScripts;
        else
            options.Scripts = [options.Scripts, mathScripts];
        end
    otherwise
        % Do not add the bundled math renderer.
end

% Folders
pTem = fullfile( fileparts( mfilename( 'fullpath' ) ), 'resources' );
pRez = fullfile( pRoot, 'resources' );
if ~isfolder( pRez ), mkdir( pRez ), end

% Check and copy stylesheets
switch options.Theme
    case "auto"
        nGmd = "github-markdown.css";
    otherwise
        nGmd = "github-markdown-" + options.Theme + ".css";
end
sCss = docmaker.dir( fullfile( pTem, [nGmd "matlaby.css" "copycode.css"] ) );
if options.MathMode == "typeset"
    sCss = docmaker.dir( sCss, fullfile( pTem, "katex.min.css" ) );
end
if isfield( options, "Stylesheets" )
    sCss = docmaker.dir( sCss, options.Stylesheets );
    assert( all( docmaker.extensions( sCss ) == ".css" ), ...
        "docmaker:InvalidValue", ...
        "Stylesheets must all have extension .css." )
end
for ii = 1:numel( sCss )
    copyfile( fullfile( sCss(ii).folder, sCss(ii).name ), pRez )
    fprintf( 1, "[+] %s\n", fullfile( pRez, sCss(ii).name ) );
end
fCss = reshape( fullfile( pRez, {sCss.name} ), size( sCss ) );

% Copy the required rights files
copyfile( fullfile( pTem, "github-markdown-css.rights" ), pRez )
fprintf( 1, "[+] %s\n", fullfile( pRez, "github-markdown-css.rights" ) );

switch options.MathMode
    case "typeset"
        copyfile( fullfile( pTem, "katex.rights" ), pRez )
        fprintf( 1, "[+] %s\n", fullfile( pRez, "katex.rights" ) );
        % Font URLs in the stylesheet are relative to its fonts subfolder.
        copyfile( fullfile( pTem, "fonts" ), fullfile( pRez, "fonts" ) )
        fprintf( 1, "[+] %s\n", fullfile( pRez, "fonts" ) );
    otherwise
        % No bundled math license or fonts are needed.
end

% Check and copy scripts
sJs = docmaker.dir( fullfile( pTem, "copycode.js" ) );
if isfield( options, "Scripts" )
    sJs = docmaker.dir( options.Scripts );
    assert( all( docmaker.extensions( sJs ) == ".js" ), ...
        "docmaker:InvalidValue", ...
        "Scripts must all have extension .js." )
end
for ii = 1:numel( sJs )
    copyfile( fullfile( sJs(ii).folder, sJs(ii).name ), pRez )
    fprintf( 1, "[+] %s\n", fullfile( pRez, sJs(ii).name ) );
end
fJs = reshape( fullfile( pRez, {sJs.name} ), size( sJs ) );

% Remove the read-only attribute from the copied resources folder (required
% from R2026b).
if isunix()
    fileattrib( pRez, "+w", "a", "s" ); %#ok<*FILEATTRIB>
else
    fileattrib( pRez, "+w", "", "s" );
end % if

% Publish
writer = matlab.io.xml.dom.DOMWriter();
writer.Configuration.XMLDeclaration = false;
writer.Configuration.FormatPrettyPrint = false;
for ii = 1:numel( sMd ) % loop over files
    fMd = fullfile( sMd(ii).folder, sMd(ii).name );
    [pMd, nMd, ~] = fileparts( fMd );
    fHtml = fullfile( pMd, nMd + ".html" );
    doc = convert( fMd, fCss, fJs, ...
        options.MathMode, options.Converter );
    writer.writeToFile( doc, fHtml, "utf-8" )
    fprintf( 1, "[+] %s\n", fHtml );
    oFiles(end+1,:) = fHtml; %#ok<AGROW>
end

% Return output
if nargout > 0
    varargout = {oFiles, pRez};
end

end % docconvert

function doc = convert( fMd, fCss, fJs, m, c )
%convert  Convert Markdown document to HTML with stylesheets and scripts
%
%  convert(md,css,js,m,c) converts the Markdown document md using math mode
%  m and converter c, and includes the requested stylesheets and scripts.

% Read Markdown from file
pMd = fileparts( fMd );
md = fileread( fMd );

% Convert Markdown to XML
xml = docmaker.md2xml( md, "MathMode", m, "Converter", c );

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
for ii = 1:numel( fCss )
    rCss = relpath( pMd, fCss{ii} );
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
for ii = 1:numel( fJs )
    rJs = relpath( pMd, fJs{ii} );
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
