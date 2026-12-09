function tf = hasunescapeddollar( md )
%docmaker.hasunescapeddollar  Test for an unescaped dollar sign
%
%   tf = docmaker.hasunescapeddollar(md) returns true if Markdown md
%   contains a dollar sign preceded by an even number of backslashes.
%   Detection is lexical, so dollars in code and URLs are included.
%
%   See also docmaker.findmath, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

tf = false;
source = char( md );
positions = find( source == '$' );
for ii = 1:numel( positions )
    jj = positions(ii) - 1;
    nBackslashes = 0;
    while jj > 0 && source(jj) == '\'
        nBackslashes = nBackslashes + 1;
        jj = jj - 1;
    end
    if mod( nBackslashes, 2 ) == 0
        tf = true;
        return
    end
end

end % hasunescapeddollar
