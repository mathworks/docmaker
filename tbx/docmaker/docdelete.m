function varargout = docdelete( pRoot )
%docdelete  Delete generated artifacts
%
%   docdelete(d) deletes the generated artifacts in the folder d. Specify d
%   as a string containing an absolute or relative path.
%
%   * HTML documents corresponding to Markdown documents
%   * the resources subfolder, "resources"
%   * the index files, "info.xml" and "helptoc.xml"
%   * the search database subfolder, "helpsearch-v4"
%
%   [files,folders] = docdelete(...) returns the absolute paths to the
%   files and folders deleted.
%
%   See also: docconvert, docrun, docindex

%   Copyright 2024-2026 The MathWorks, Inc.

arguments
    pRoot (1,1) string {mustBeFolder}
end

% Resolve the absolute root
[~, aRoot] = fileattrib( pRoot );
pRoot = string( aRoot.Name );

% Initialize output
oFiles = strings( 0, 1 );
oFolders = strings( 0, 1 );

% Find HTML paths corresponding to Markdown files
sMd = dir( fullfile( pRoot, "**", "*.md" ) );
sMd([sMd.isdir]) = [];
fMd = fullfile( string( {sMd.folder} ), string( {sMd.name} ) );
[pMd, nMd] = fileparts( fMd );
fHtml = fullfile( pMd, nMd + ".html" );

% Delete HTML and optional XML and JSON files
nOptional = ["info.xml", "helptoc.xml", "helpindex.xml", "custom_toolbox.json"];
fOptional = fullfile( pRoot, nOptional );
for f = [fHtml, fOptional]
    if isfile( f )
        delete( f )
        if ~isfile( f )
            fprintf( 1, "[-] %s\n", f );
            oFiles(end+1,:) = f; %#ok<AGROW>
        end
    end
end

% Delete resources and help search folders
sHelp = dir( fullfile( pRoot, "helpsearch-v*" ) );
pFolders = fullfile( pRoot, ["resources", string( {sHelp.name} )] );
for p = pFolders
    if isfolder( p )
        rmdir( p, "s" )
        fprintf( 1, "[-] %s\n", p );
        oFolders(end+1,:) = p; %#ok<AGROW>
    end
end

% Return outputs
if nargout > 0
    varargout{1} = oFiles;
    varargout{2} = oFolders;
end

end % docdelete
