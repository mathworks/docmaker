function [p, ok] = abspath( p )
%docmaker.abspath  Resolve existing paths to absolute paths, in stored case
%
%   p = docmaker.abspath(p) resolves a string array of existing files and
%   folders. Relative paths start at the current MATLAB folder. The
%   result preserves the input shape and routes through symbolic links
%   and junctions. Missing paths raise docmaker:NotFound.
%
%   [p,ok] = docmaker.abspath(p) returns a logical column vector ok
%   with one flag per input in linear order. A flag is true when both
%   the basename and parent spelling are verified. Lookup failures may
%   leave supplied spelling in the result.
%
%   See also: pwd, isfile, isfolder, docmaker.dir

%   Copyright 2027 The MathWorks, Inc.

if nargout > 1
    [p, verified] = docmaker.dirutils( "path", p );
    ok = all( verified, 2 );
else
    p = docmaker.dirutils( "path", p );
end

end % abspath
