function [p, verified] = path( p )
%docmaker.path  Resolve existing paths to absolute paths in stored case
%
%   p = docmaker.path(p) resolves a string array of existing files and
%   folders. Relative paths start at the current MATLAB folder. The
%   result preserves the input shape and routes through symbolic links
%   and junctions. Missing paths raise docmaker:NotFound.
%
%   [p, verified] = docmaker.path(p) returns a logical matrix with one
%   row per input in linear order. Its columns indicate verified
%   basename and parent spelling. Lookup failures may leave supplied
%   spelling in the result, with the corresponding flag set to false.
%
%   See also: pwd, isfile, isfolder, docmaker.dir

%   Copyright 2027 The MathWorks, Inc.

if nargout > 1
    [p, verified] = docmaker.dirutils( "path", p );
else
    p = docmaker.dirutils( "path", p );
end

end % path
