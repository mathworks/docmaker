function varargout = docdelete( pRoot )
%docdelete  Delete generated artifacts
%
%   docdelete(r) deletes generated artifacts in the documentation root
%   folder r. Specify r as a string containing an absolute or
%   relative path.
%
%   * HTML documents corresponding to Markdown documents
%   * the resources subfolder, "resources"
%   * the index files, "info.xml" and "helptoc.xml"
%   * the search database subfolder, "helpsearch-v4" (or similar)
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

% Find HTML files with corresponding Markdown sources
tAll = docmaker.dir( fullfile( pRoot, "**", "*" ) );
isMd = tAll.isdir == false & lower( tAll.extension ) == ".md";
isHtml = tAll.isdir == false & lower( tAll.extension ) == ".html";
hasMd = ismember( tAll{:,["folder","name"]}, ...
    tAll{isMd,["folder","name"]}, "rows" );
fHtml = tAll.file(isHtml&hasMd);

% Add index files and toolbox metadata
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
tDb = docmaker.dir( fullfile( pRoot, "helpsearch-v*" ) );
pDb = tDb.file(tDb.isdir);
pRez = fullfile( pRoot, "resources" );
pFolders = [pRez; pDb];

% Delete derived folders
ok = false( size( pFolders ) );
for ii = 1:numel( pFolders )
    if isfolder( pFolders(ii) )
        ok(ii) = rmdir( pFolders(ii), "s" ) ~= 0;
        if ok(ii)
            fprintf( 1, "[-] %s\n", pFolders(ii) );
        end
    end
end
pFolders(~ok,:) = [];

% Return outputs
if nargout > 0
    varargout = {fFiles, pFolders};
end

end % docdelete
