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
[~, aRoot] = fileattrib( pRoot ); %#ok<*FILEATTRIB>
pRoot = string( aRoot.Name );

% Find derived files
[~, ~, pMd, nMd, ~, xMd] = docmaker.dir( fullfile( pRoot, "**", "*.md" ) );
pMd(xMd) = [];
nMd(xMd) = [];
fHtml = fullfile( pMd, nMd + ".html" );
fXml = fullfile( pRoot, ["info.xml"; "helptoc.xml"; "helpindex.xml"] );
fJson = fullfile( pRoot, "custom_toolbox.json" );
fFiles = [fHtml; fXml; fJson];

% Delete derived files
ok = false( size( fFiles ) );
for ii = 1:numel( fFiles )
    if isfile( fFiles(ii) )
        delete( fFiles(ii) )
        ok(ii) = ~isfile( fFiles(ii) );
        if ok(ii)
            fprintf( 1, "[-] %s\n", fFiles(ii) );
        end
    end
end
fFiles(~ok) = [];

% Find derived folders
[~, fDb, ~, ~, ~, xDb] = docmaker.dir( fullfile( pRoot, "helpsearch-v*" ) );
fDb(~xDb) = [];
fRez = fullfile( pRoot, "resources" );
fFolders = [fRez; fDb];

% Delete derived folders
ok = false( size( fFolders ) );
for ii = 1:numel( fFolders )
    if isfolder( fFolders(ii) )
        ok(ii) = rmdir( fFolders(ii), "s" ) ~= 0;
        if ok(ii)
            fprintf( 1, "[-] %s\n", fFolders(ii) );
        end
    end
end
fFolders(~ok,:) = [];

% Return outputs
if nargout > 0
    varargout = {fFiles, fFolders};
end

end % docdelete
