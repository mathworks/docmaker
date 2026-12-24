function [s, f, p, n, e, x] = dir( q )
%docmaker.dir  List files and folders
%
%   s = docmaker.dir(q) lists files and folders matching the absolute or
%   relative path(s) q. The output s is a struct array of file and folder
%   attributes with fields name, folder, date, bytes, isdir, and datenum.
%
%   s = docmaker.dir(q1,q2,...) combines the results for multiple inputs.
%
%   [s,f,p,n,e,x] = docmaker.dir(...) also returns the absolute paths f,
%   folders p, names n, extensions e, and folder flags x.
%
%   The wildcard * matches characters within a path component. Use ** as
%   a path component to search subfolders recursively. Literal folder
%   paths list the entries directly inside each folder.
%
%   docmaker.dir extends dir by combining multiple inputs, deduplicating
%   the output, and checking that literal paths exist. Deduplication uses
%   case-sensitive full path comparisons.
%
%   See also: dir, fileparts

%   Copyright 2024-2026 The MathWorks, Inc.

arguments ( Repeating )
    q (1,:) string {mustBeNonmissing}
end

% Combine inputs
q = reshape( [strings(1,0), q{:}], [], 1 );

% Look up each path and report missing literals in input order
c = arrayfun( @dir, q, "UniformOutput", false );
for ii = 1:numel( q )
    if ~contains( q(ii), "*" ) && isempty( c{ii} )
        error( "docmaker:NotFound", "Path ""%s"" not found.", q(ii) )
    end
end

% Combine and deduplicate
s = vertcat( dir( "" ), c{:} ); % combine
f = fullfile( {s.folder}, {s.name} ); % recompose
f = string( reshape( f, [], 1 ) ); % normalize
[~, i] = unique( f, "stable" ); % unique
s = s(i); % select

% Return additional requested outputs
if nargout >= 2
    f = f(i);
end
if nargout >= 3
    [p, n, e] = fileparts( f );
end
if nargout >= 6
    x = reshape( logical( [s.isdir] ), [], 1 ); % folder
end

end % dir
