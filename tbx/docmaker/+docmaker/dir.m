function out = dir( q, options )
%docmaker.dir  List files and folders in stored case
%
%   t = docmaker.dir(q) lists files and folders matching the absolute or
%   relative path(s) q. The output t is a table with variables file,
%   folder, name, extension, date, bytes, isdir, and ok. The file
%   variable contains the full path. The ok variable is true for
%   an entry when both its basename and folder spelling are verified.
%
%   t = docmaker.dir(q1,q2,...) combines the results for multiple inputs.
%
%   s = docmaker.dir(...,OutputType="struct") returns the built-in dir
%   struct format. The name field includes the extension. Specify
%   OutputType="table" to return the table described above (default).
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

arguments
    options.OutputType (1,1) string ...
        {mustBeMember(options.OutputType,["table","struct"])} = "table"
end

% Combine inputs
q = reshape( [strings(1,0), q{:}], [], 1 );

% Look up each path and report missing literals in input order
asStruct = options.OutputType == "struct";
if asStruct
    dd = arrayfun( @(x) docmaker.dirutils( "dir", x ), q, ...
        "UniformOutput", false );
else
    [dd, verified] = arrayfun( @(x) docmaker.dirutils( "dir", x ), q, ...
        "UniformOutput", false );
end
found = contains( q, "*" ) | ~cellfun( @isempty, dd );
if any( ~found )
    error( "docmaker:NotFound", ...
        "Path(s) not found:\n    %s", ...
        strjoin( q(~found), newline + "    " ) )
end

% Combine and deduplicate
s = vertcat( dir( "" ), dd{:} ); % combine
f = fullfile( {s.folder}, {s.name} ); % recompose
f = string( reshape( f, [], 1 ) ); % normalize
[~, i, group] = unique( f, "stable" );
s = s(i); % select
if asStruct
    out = s;
    return
end
f = f(i);

% Merge verification flags for duplicate paths
rows = vertcat( false(0,2), verified{:} );
ok = false( numel(i), 1 );
if ~isempty( i )
    ok = accumarray( group, rows(:,1), [], @any ) & ...
        accumarray( group, rows(:,2), [], @any );
end
% Prepare table columns
[p, n, e] = fileparts( f );
m = string( reshape( {s.date}, [], 1 ) );
b = reshape( [s.bytes], [], 1 );
d = reshape( logical( [s.isdir] ), [], 1 ); % folder

% Build table
out = table( f, p, n, e, m, b, d, ok, 'VariableNames', ...
    ["file", "folder", "name", "extension", "date", "bytes", "isdir", "ok"] );

end % dir
