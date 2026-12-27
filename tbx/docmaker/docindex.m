function varargout = docindex( pRoot )
%docindex  Create info.xml and helptoc.xml from helptoc.md
%
%   docindex(r) creates documentation index files info.xml and helptoc.xml
%   and the search database helpsearch-v4 (or similar) in the documentation
%   root folder r, using helptoc.md as the table of contents. Specify r as
%   a string containing an absolute or relative path.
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
pRoot = docmaker.fspath( pRoot );

% Read helptoc.md
fToc = fullfile( pRoot, "helptoc.md" ); % source
if isfile( fToc )
    try
        mToc = fileread( fToc );
    catch e
        throw( addCause( MException( "docmaker:OperationFailed", ...
            "Cannot read table of contents ""%s"".", fToc ), e ) )
    end
else
    error( "docmaker:NotFound", ...
        "Table of contents ""%s"" not found.", fToc )
end
xToc = docmaker.md2xml( mToc ); % convert
docmaker.replacelinks( xToc, ".md", ".html" ) % replace links

% Extract name
h1 = xToc.getElementsByTagName( "h1" ); % headings
if h1.Length == 0
    name = "Unknown Toolbox"; % unknown
else
    name = docmaker.removeemojis( h1.node( 1 ).TextContent ); % first heading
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
pDb = builddb( pRoot );
fprintf( 1, "[+] %s\n", pDb ); % echo
fDrool = fullfile( pRoot, "custom_toolbox.json" ); % drool
if isfile( fDrool ), delete( fDrool ), end % clean up

% Return outputs
if nargout > 0
    varargout = {[fInfo; fHelp], pDb};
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

function pDb = builddb( pRoot )
%builddb  Build documentation search database
%
%   db = builddb(r) builds the documentation search database in the folder
%   r and returns the path to the database folder.

% Setup
pTemp = tempname( pRoot ); % tempdir
e = []; % exception

% Backup
mkdir( pTemp )
sDb = dir( fullfile( pRoot, "helpsearch-v*" ) );
sDb = sDb([sDb.isdir]);
for ii = 1:numel( sDb )
    src = fullfile( sDb(ii).folder, sDb(ii).name );
    movefile( src, pTemp )
end

% Build
try
    evalc( "builddocsearchdb( char( pRoot ) )" ); % build
    sDb = dir( fullfile( pRoot, "helpsearch-v*" ) ); % search
    sDb = sDb([sDb.isdir]); % only folders
    assert( isscalar( sDb ), "docmaker:OperationFailed", ...
        "Found %d search databases in ""%s"" after indexing.", ...
        numel( sDb ), pRoot )
    pDb = string( fullfile( sDb.folder, sDb.name ) ); % to return
catch e
    sDb = dir( fullfile( pRoot, "helpsearch-v*" ) );
    sDb = sDb([sDb.isdir]);
    for ii = 1:numel( sDb )
        rmdir( fullfile( sDb(ii).folder, sDb(ii).name ), "s" )
    end
end

% Restore
sDb = dir( fullfile( pTemp, "helpsearch-v*" ) );
sDb = sDb([sDb.isdir]);
for ii = 1:numel( sDb )
    src = fullfile( sDb(ii).folder, sDb(ii).name );
    dst = fullfile( pRoot, sDb(ii).name );
    if ~isfolder( dst ) && ~isfile( dst )
        movefile( src, dst )
    end
end
rmdir( pTemp, "s" )

% Issues?
if ~isempty( e ), rethrow( e ), end

end % builddb
