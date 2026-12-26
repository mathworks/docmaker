function s = superfolder( p )
%docmaker.superfolder  Common ancestor folder
%
%   s = docmaker.superfolder(p) returns the absolute path to the deepest
%   common ancestor of the folders p, specified as a vector of strings.
%   The output s is a string.
%
%   s = docmaker.superfolder(p1,p2,...) combines the folders in p1, p2, ...
%   before finding their common ancestor.
%
%   The folders must exist. If the folder list is empty or there is no
%   common ancestor, the output is "".
%
%   See also: fileattrib, fileparts

%   Copyright 2024-2026 The MathWorks, Inc.

arguments ( Repeating )
    p (1,:) string {mustBeFolder}
end

% Combine inputs
p = [strings(1,0), p{:}];

% Resolve absolute folder paths
for ii = 1:numel( p )
    [~, a] = fileattrib( p(ii) ); %#ok<*FILEATTRIB>
    p(ii) = string( a.Name );
end
p = docmaker.pathcase( p );

% Process
if isempty( p )
    s = ""; % degenerate case
else
    as = ancestors( p(1) ); % initialize
    for ii = 2:numel( p )
        as = intersect( as, ancestors( p(ii) ), "stable" );
        if isempty( as )
            s = "";
            return
        end
    end
    s = as(end);
end

end % superfolder

function a = ancestors( p )
%ancestors  List folder ancestors
%
%   a = ancestors(p) returns the absolute folder path p and its ancestors
%   as a vector of strings, ordered from root to branch.

a = p; % start with branch
while true
    [p, n, e] = fileparts( p ); % folder names can include dots
    if strlength( n + e ) == 0 % root
        break
    else
        a = [p, a]; %#ok<AGROW> % prepend
    end
end
if startsWith( a(1), "\\" ), a = a(2:end); end % UNC

end % ancestors
