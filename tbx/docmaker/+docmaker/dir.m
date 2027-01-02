function out = dir( q, options )
%docmaker.dir  List files and folders, in stored case
%
%   t = docmaker.dir(q) lists files and folders matching the absolute or
%   relative path(s) q. The output t is a table with variables file,
%   folder, name, extension, date, bytes, isdir, and verified. file
%   contains the full path, and verified is true when both the folder
%   and basename match their stored spelling.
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
%   See also: dir, fileparts, fullfile, docmaker.abspath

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
if options.OutputType == "struct"
    dd = arrayfun( @(x) docmaker.dirutils( "dir", x ), q, ...
        "UniformOutput", false );
else
    [dd, verified] = arrayfun( @(x) docmaker.dirutils( "dir", x ), q, ...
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
[~, i, j] = unique( f, "stable" );
s = s(i); % select

switch options.OutputType
    case "struct"
        out = s;

    case "table"
        % Merge verification flags for duplicate paths
        verified = vertcat( false(0,2), verified{:} );
        verified = [accumarray( j, verified(:,1), [], @any ), ...
            accumarray( j, verified(:,2), [], @any )];
        v = all( verified, 2 );
        % Prepare table columns
        f = f(i);
        [p, n, e] = fileparts( f );
        m = string( reshape( {s.date}, [], 1 ) );
        b = reshape( [s.bytes], [], 1 );
        d = reshape( logical( [s.isdir] ), [], 1 ); % folder
        % Create table
        out = table( f, p, n, e, m, b, d, v, 'VariableNames', ...
            ["file", "folder", "name", "extension", "date", "bytes", ...
                "isdir", "verified"] );
end

end % dir
