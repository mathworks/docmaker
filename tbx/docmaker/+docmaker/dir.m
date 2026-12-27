function t = dir( q )
%docmaker.dir  List files and folders
%
%   t = docmaker.dir(q) lists files and folders matching the absolute or
%   relative path(s) q. The output t is a table of file and folder
%   attributes with fields file, folder, name, extension, date, bytes,
%   and isdir. The file field contains the full path.
%
%   t = docmaker.dir(q1,q2,...) combines the results for multiple inputs.
%
%   In a wildcard path, * matches characters within a path component.
%   Use ** as a path component to search subfolders recursively.
%   Wildcard paths with no matches are permitted.
%
%   A literal file path lists that file. A literal folder path lists its
%   immediate contents. Non-matching literal paths are not permitted.
%
%   Paths are resolved to file system spellings where possible. This
%   behavior differs from built-in dir and fileattrib, which preserve the
%   query spelling for literal path components.
%
%   See also: dir, fileparts, docmaker.fspath

%   Copyright 2024-2026 The MathWorks, Inc.

arguments ( Repeating )
    q (1,:) string {mustBeNonmissing}
end

% Combine inputs
q = reshape( [strings(1,0), q{:}], [], 1 );

% Look up each path and report missing literals in input order
dd = arrayfun( @dir, q, "UniformOutput", false );
ok = contains( q, "*" ) | ~cellfun( @isempty, dd );
if any( ~ok )
    error( "docmaker:NotFound", ...
        "Path(s) not found:\n    %s", ...
        strjoin( q(~ok), newline + "    " ) )
end

% Combine and deduplicate
s = vertcat( dir( "" ), dd{:} ); % combine
f = fullfile( {s.folder}, {s.name} ); % recompose
f = string( reshape( f, [], 1 ) ); % normalize
f = docmaker.fspath( f ); % file system case
[~, i] = unique( f, "stable" ); % unique
s = s(i); % select
f = f(i);

% Prepare table columns
[p, n, e] = fileparts( f );
m = string( reshape( {s.date}, [], 1 ) );
b = reshape( [s.bytes], [], 1 );
d = reshape( logical( [s.isdir] ), [], 1 ); % folder

% Build table
t = table( f, p, n, e, m, b, d, 'VariableNames', ...
    ["file", "folder", "name", "extension", "date", "bytes", "isdir"] );

end % dir
