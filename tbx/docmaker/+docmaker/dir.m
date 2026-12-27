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
%   The wildcard * matches characters within a path component. Use ** as
%   a path component to search subfolders recursively. Literal folder
%   paths list the entries directly inside each folder.
%
%   docmaker.dir extends dir by combining multiple inputs, deduplicating
%   the output, and checking that literal paths exist. Deduplication uses
%   case-sensitive full path comparisons.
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
folders = reshape( string( {s.folder} ), [], 1 );
names = reshape( string( {s.name} ), [], 1 );
f = fullfile( folders, names );

% Directory listings and final-component wildcards give stored names
[~, n, e] = fileparts( q );
listed = contains( n + e, "*" ) | isfolder( q );
listed = repelem( listed, cellfun( @numel, dd ) );
lookup = f;
lookup(listed) = folders(listed);
f = docmaker.fspath( lookup );
f(listed) = fullfile( f(listed), names(listed) );

[~, i] = unique( f, "stable" );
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
