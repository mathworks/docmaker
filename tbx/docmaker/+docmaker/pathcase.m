function paths = pathcase( paths )
%pathcase  Resolve stored casing of absolute paths
%   paths = docmaker.pathcase(paths) uses directory listings to recover
%   the stored spelling of existing path components.

%   Copyright 2026 The MathWorks, Inc.

if isempty( paths ), return, end

resolved = containers.Map( 'KeyType', 'char', 'ValueType', 'char' );
listings = containers.Map( 'KeyType', 'char', 'ValueType', 'any' );
for ii = 1:numel( paths )
    paths(ii) = resolve( paths(ii) );
end

    function path = resolve( path )
        key = char( path );
        if isKey( resolved, key )
            path = string( resolved(key) );
            return
        end

        [folder, name, extension] = fileparts( path );
        name = name + extension;
        if name == "" || folder == ""
            if ispc && endsWith( path, ":\" )
                path = upper( path );
            end
            return
        end

        % A UNC share is an anchor, with no parent directory to list
        if ispc && startsWith( folder, "\\" ) && count( folder, "\" ) == 2
            return
        end

        folder = resolve( folder );
        folderKey = char( folder );
        if ~isKey( listings, folderKey )
            listing = dir( fullfile( folder, "*" ) );
            listings(folderKey) = string( {listing.name} );
        end
        names = listings(folderKey);
        idx = find( names == name, 1 );
        if isempty( idx )
            idx = find( strcmpi( names, name ) );
        end
        if isscalar( idx )
            name = names(idx);
        end

        path = fullfile( folder, name );
        resolved(key) = char( path );
    end

end % pathcase
