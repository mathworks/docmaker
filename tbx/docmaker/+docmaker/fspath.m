function s = fspath( s )
%docmaker.fspath  Return file and folder absolute paths, as stored
%
%   q = docmaker.fspath(p) returns file and folder paths as stored by the
%   file system. Specify p as absolute paths such as those returned by dir
%   or fileattrib.
%
%   On case-insensitive file systems, different spellings can refer to the
%   same file or folder. MATLAB reports the supplied spelling for literal
%   paths, and this may differ from the stored spelling.
%
%   On Windows, drive letters are returned in uppercase and UNC server
%   and share names are returned in lowercase.
%
%   See also: docmaker.dir, fileparts

%   Copyright 2026 The MathWorks, Inc.

if isempty( s ), return, end

resolved = containers.Map( 'KeyType', 'char', 'ValueType', 'char' );
contents = containers.Map( 'KeyType', 'char', 'ValueType', 'any' );

f = cellstr( s );
for ii = 1:numel( f )
    f{ii} = resolve( f{ii} );
end
s = string( f );

    function f = resolve( f )
        %resolve  Resolve a single file or folder path

        % Look in cache
        fk = f;
        if isKey( resolved, fk )
            f = resolved(fk);
            return
        end

        % Pull apart
        [p, n, e] = fileparts( f );

        % Resolve
        if isempty( [n, e] ) % root

            if ispc && endsWith( f, ':\' )
                f = upper( f ); % normalize drive letters
            end

        elseif ispc && startsWith( p, '\\' ) && count( p, '\' ) == 2 % UNC

            if ~any( strcmp( p, {'\\?', '\\.'} ) )
                f = lower( f ); % normalize server and share names
            end

        else

            % Resolve parent
            p = resolve( p );

            % List parent contents
            pk = p;
            if isKey( contents, pk )
                nn = contents(pk);
            else
                listing = dir( fullfile( p, '*' ) );
                nn = {listing.name};
                contents(pk) = nn;
            end

            % Prefer case sensitive match, otherwise try case insensitive
            ne = [n, e];
            if ~any( strcmp( nn, ne ) )
                % Find case insensitive match(es)
                i = find( strcmpi( nn, ne ), 2 );
                % Use the stored spelling only if the match is unique
                if isscalar( i ), ne = nn{i}; end
            end

            % Put back together
            f = fullfile( p, ne );

            % Store in cache
            resolved(fk) = f;

        end

    end % resolve

end % fspath
