function s = dir( p )
%docmaker.dir  List files and folders
%
%   s = docmaker.dir(p) lists files and folders matching the absolute or
%   relative path(s) p. The output s is a struct array of file and folder
%   attributes with fields name, folder, date, bytes, isdir, and datenum.
%
%   s = docmaker.dir(p1,p2,...) combines the results for multiple inputs.
%
%   The wildcard * matches characters within a path component. Use ** as
%   a path component to search subfolders recursively. Literal folder
%   paths list the entries directly inside each folder.
%
%   docmaker.dir extends dir by combining multiple inputs, deduplicating
%   the output, and checking that literal paths exist. Deduplication uses
%   case-sensitive full path comparisons.
%
%   See also: dir

%   Copyright 2024-2026 The MathWorks, Inc.

arguments ( Repeating )
    p (1,:) string {mustBeNonmissing}
end

% Combine inputs
p = reshape( [strings(1,0), p{:}], [], 1 );

% Look up each path and report missing literals in input order
c = arrayfun( @dir, p, "UniformOutput", false );
for ii = 1:numel( p )
    if ~contains( p(ii), "*" ) && isempty( c{ii} )
        error( "docmaker:NotFound", "Path ""%s"" not found.", p(ii) )
    end
end

% Combine and deduplicate
s = vertcat( dir( "" ), c{:} ); % combine
f = fullfile( {s.folder}, {s.name} ); % recompose
f = string( reshape( f, [], 1 ) ); % normalize
[~, i] = unique( f, "stable" ); % unique
s = s(i); % select

end % dir
