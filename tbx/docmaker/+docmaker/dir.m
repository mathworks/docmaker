function [t, verified] = dir( q )
%docmaker.dir  List files and folders
%
%   t = docmaker.dir(q) lists files and folders matching the absolute or
%   relative path(s) q. The output t is a table of file and folder
%   attributes with fields file, folder, name, extension, date, bytes,
%   and isdir. The file field contains the full path.
%
%   t = docmaker.dir(q1,q2,...) combines the results for multiple inputs.
%
%   [t, verified] = docmaker.dir(...) returns two logical columns per
%   row of t. They indicate verified basename and folder spelling.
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
%   See also: dir, fileparts

%   Copyright 2024-2026 The MathWorks, Inc.

arguments ( Repeating )
    q (1,:) string {mustBeNonmissing}
end

% Combine inputs
q = reshape( [strings(1,0), q{:}], [], 1 );

% Look up each path and report missing literals in input order
if nargout > 1
    [dd, proof] = arrayfun( @(x) docmaker.dirutils( "dir", x ), q, ...
        "UniformOutput", false );
else
    dd = arrayfun( @(x) docmaker.dirutils( "dir", x ), q, ...
        "UniformOutput", false );
end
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
if nargout > 1
    [~, i, group] = unique( f, "stable" );
    rows = vertcat( false(0,2), proof{:} );
    verified = false( numel(i), 2 );
    if ~isempty( i )
        verified(:,1) = accumarray( group, rows(:,1), [], @any );
        verified(:,2) = accumarray( group, rows(:,2), [], @any );
    end
else
    [~, i] = unique( f, "stable" );
end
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
