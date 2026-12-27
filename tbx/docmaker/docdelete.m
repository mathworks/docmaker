function varargout = docdelete( pRoot, options )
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
%   docdelete(...,"Force",f) controls which HTML files to delete. With
%   Force="on", all HTML files in r and its subfolders are deleted,
%   including orphaned and separately authored files. With Force="off"
%   (default), only HTML files with matching Markdown files are deleted.
%
%   [files,folders] = docdelete(...) returns the absolute paths to the
%   files and folders deleted.
%
%   See also: docconvert, docrun, docindex

%   Copyright 2024-2026 The MathWorks, Inc.

arguments
    pRoot (1,1) string {mustBeFolder}
    options.Force (1,1) matlab.lang.OnOffSwitchState = "off"
end

% Resolve the absolute root
[~, aRoot] = fileattrib( pRoot ); %#ok<*FILEATTRIB>
pRoot = string( aRoot.Name );
pRoot = docmaker.fspath( pRoot );

% Find HTML files to delete
tAll = docmaker.dir( fullfile( pRoot, "**", "*" ) );
isHtml = tAll.isdir == false & lower( tAll.extension ) == ".html";
if options.Force % all HTML files
    fHtml = tAll.file(isHtml);
else
    isMd = tAll.isdir == false & lower( tAll.extension ) == ".md";
    hasMd = ismember( tAll{:,["folder","name"]}, ...
        tAll{isMd,["folder","name"]}, "rows" );
    fHtml = tAll.file(isHtml & hasMd);
end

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
