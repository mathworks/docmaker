function varargout = docindex( pRoot )
%docindex  Create info.xml and helptoc.xml from helptoc.md
%
%   docindex(d) creates documentation index files info.xml and helptoc.xml
%   and the search database helpsearch-v4 in the folder d, using helptoc.md
%   as the table of contents. Specify d as a string containing an absolute
%   or relative path.
%
%   [xml,db] = docindex(...) returns the absolute paths to the index files
%   xml and the search database db created.
%
%   See also: docconvert, docrun, docdelete, builddocsearchdb

%   Copyright 2020-2026 The MathWorks, Inc.

arguments
    pRoot (1,1) string {mustBeFolder}
end

% Resolve the absolute root
[~, aRoot] = fileattrib( pRoot ); %#ok<*FILEATTRIB>
pRoot = string( aRoot.Name );

% Read helptoc.md
fToc = fullfile( pRoot, "helptoc.md" ); % source
if isfile( fToc )
    try
        mToc = fileread( fToc );
    catch
        error( "docmaker:OperationFailed", ...
            "Cannot read table of contents ""%s"".", fToc )
    end
else
    error( "docmaker:NotFound", ...
        "Table of contents ""%s"" not found.", fToc )
end
xToc = docmaker.md2xml( mToc ); % convert
docmaker.replacelinks( xToc, ".md", ".html" ) % replace links

% Extract name
h1 = docmaker.list2array( xToc.getElementsByTagName( "h1" ) ); % headings
if isempty( h1 )
    name = "Unknown Toolbox"; % unknown
else
    name = docmaker.removeemojis( h1(1).TextContent ); % first heading
end

% Write info.xml
xInfo = infoxml( name ); % build
writer = matlab.io.xml.dom.DOMWriter(); % writer
writer.Configuration.FormatPrettyPrint = true;
fInfo = fullfile( pRoot, "info.xml" ); % output
writer.writeToFile( xInfo, fInfo ) % write
fprintf( 1, "[+] %s\n", fInfo ); % echo

% Write helptoc.xml
transformer = matlab.io.xml.transform.Transformer(); % transformer
oToc = matlab.io.xml.transform.SourceDocument( xToc ); % input
pTem = fullfile( fileparts( mfilename( "fullpath" ) ), "resources" ); % templates
fXsl = fullfile( pTem, "helptoc.xsl" );
oXsl = matlab.io.xml.transform.StylesheetSourceFile( fXsl ); % stylesheet
fHelp = fullfile( pRoot, "helptoc.xml" );
oHelp = matlab.io.xml.transform.ResultFile( fHelp ); % output
transform( transformer, oToc, oXsl, oHelp ); % transform
fprintf( 1, "[+] %s\n", fHelp ); % echo

% Build search database
fDb = buildsearchdb( pRoot );
fprintf( 1, "[+] %s\n", fDb ); % echo
fDrool = fullfile( pRoot, "custom_toolbox.json" ); % drool
if isfile( fDrool ), delete( fDrool ), end % clean up

% Return outputs
if nargout > 0
    varargout = {[fInfo; fHelp], fDb};
end

end % docindex

function doc = infoxml( name )
%infoxml  Create info.xml document
%
%   x = infoxml(n) creates an info.xml document x with name n.

arguments
    name (1,1) string
end

% Handle inputs
if endsWith( name, " Toolbox" )
    name = extractBefore( name, " Toolbox" );
end

% Create document
doc = matlab.io.xml.dom.Document( "productinfo" );
doc.XMLStandalone = true;
info = doc.getDocumentElement(); % root

% Add elements
addElement( info, "matlabrelease", matlabRelease().Release )
addElement( info, "name", name )
addElement( info, "type", "toolbox" )
addElement( info, "icon", "$toolbox/matlab/icons/bookicon.gif" )
addElement( info, "help_location", "." )

end % infoxml

function addElement( parent, name, value )
%addElement  Add element to node
%
%  addElement(p,n,v) adds an element with tag name n and value v to the
%  parent node p.

doc = parent.getOwnerDocument(); % document
element = doc.createElement( name ); % create
parent.appendChild( element ); % add
text = doc.createTextNode( value ); % create
element.appendChild( text ); % add

end % addElement

function pDb = buildsearchdb( pRoot )
%buildsearchdb  Build and identify the search database
%   pDb = buildsearchdb(pRoot) builds the search database pDb in pRoot.

pOld = searchfolders( pRoot );
pBackup = "";
if ~isempty( pOld )
    pBackup = string( tempname( pRoot ) );
    mkdir( pBackup )
end

try
    % Set existing databases aside so the new database is unambiguous.
    for ii = 1:numel( pOld )
        movefile( pOld(ii), pBackup )
    end
    evalc( 'builddocsearchdb( char( pRoot ) )' );
    pDb = searchfolders( pRoot );
    if ~isscalar( pDb )
        error( "docmaker:OperationFailed", ...
            "Expected one search database in ""%s"" after indexing, found %d.", ...
            pRoot, numel( pDb ) )
    end
catch e
    if pBackup ~= ""
        try
            restoresearchdb( pRoot, pBackup, "" )
        catch restoreError
            e = addCause( e, restoreError );
        end
    end
    rethrow( e )
end

if pBackup ~= ""
    restoresearchdb( pRoot, pBackup, pDb )
end

end % buildsearchdb

function p = searchfolders( pRoot )
%searchfolders  Find search database folders
%   p = searchfolders(pRoot) returns the search database folders in pRoot.

[~, p, ~, ~, ~, x] = docmaker.dir( fullfile( pRoot, "helpsearch-v*" ) );
p(~x) = [];

end % searchfolders

function restoresearchdb( pRoot, pBackup, pDb )
%restoresearchdb  Restore search databases from temporary storage
%   restoresearchdb(pRoot,pBackup,pDb) restores saved databases to pRoot
%   and keeps the new database pDb. Pass "" after a failed build.

pSaved = searchfolders( pBackup );
for ii = 1:numel( pSaved )
    [~, n, e] = fileparts( pSaved(ii) );
    p = fullfile( pRoot, n + e );
    if isfolder( p ) && strcmpi( p, pDb )
        continue
    end
    if pDb == "" && isfolder( p )
        % Set aside a partial replacement before restoring the original.
        movefile( p, tempname( pBackup ) )
    end
    if isfolder( p ) || isfile( p )
        error( "docmaker:OperationFailed", ...
            "Could not restore search database ""%s"" from ""%s"" because the destination exists.", ...
            p, pSaved(ii) )
    end
    movefile( pSaved(ii), p )
end
rmdir( pBackup, "s" )

end % restoresearchdb
