function s = fspath( s )
%docmaker.fspath  Absolute paths, in file system case
%
%   p = docmaker.fspath(p) resolves absolute file and folder paths as
%   stored by the file system. Specify p as a string array of existing
%   paths, for example, using paths obtained from dir or fileattrib.
%
%   On case-insensitive file systems, different spellings can refer to the
%   same file or folder. MATLAB reports the supplied spelling for literal
%   paths, and this may differ from the stored spelling.
%
%   If a folder's contents cannot be listed, paths to entries in that
%   folder are retained as supplied. Ambiguous, case-insensitive matches
%   are also retained as supplied.
%
%   On Windows, drive letters are normalized to uppercase and UNC server
%   and share names to lowercase.
%
%   See also: docmaker.dir, fileparts

%   Copyright 2026 The MathWorks, Inc.

if isempty( s ), return, end % avoid creating maps

% Maintain maps of resolved paths and folder contents
resolved = containers.Map( 'KeyType', 'char', 'ValueType', 'char' );
contents = containers.Map( 'KeyType', 'char', 'ValueType', 'any' );

% Loop over paths; recursive resolver is chars-in, chars-out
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
                try
                    d = dir( fullfile( p, '*' ) );
                    nn = {d.name};
                catch % cannot list parent contents
                    nn = {};
                end
                contents(pk) = nn;
            end

            % Match supplied path to contents, preferring case-sensitive matches
            ne = [n, e];
            if ~any( strcmp( nn, ne ) ) % no case-sensitive match
                i = find( strcmpi( nn, ne ) ); % try case-insensitive matches
                switch numel( i )
                    case 0 % no match
                        if isempty( nn ) && (isfile( f ) || isfolder( f ))
                            % An unreadable folder can give an empty listing
                        else
                            error( "docmaker:NotFound", ...
                                "Path ""%s"" not found.", ...
                                fullfile( p, ne ) )
                        end
                    case 1 % unique
                        ne = nn{i};
                    otherwise % ambiguous
                        % Unicode case folding can equate distinct names,
                        % such as the Kelvin sign and the letter K.
                        % Keep the supplied spelling to avoid choosing one.
                end
            end

            % Put back together
            f = fullfile( p, ne );

            % Store in cache
            resolved(fk) = f;

        end

    end % resolve

end % fspath
