function gitlabwarnmath( md )
%docmaker.gitlabwarnmath  Warn when GitLab may recognize math
%
%   docmaker.gitlabwarnmath(md) warns if unescaped dollar signs occur in
%   Markdown md, because the GitLab Markdown API may recognize them as
%   math even when MathMode is "off". Escape dollar signs where ordinary
%   Markdown behavior is required.
%
%   Detection is lexical, so dollars in code and URLs can also trigger the
%   warning.
%
%   See also docmaker.gitlabpost, docmaker.mathpre, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

% Find escaped dollars by the parity of their preceding backslash run.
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
        warning( "docmaker:UnsupportedOperation", ...
            "GitLab may recognize math despite MathMode=""off"". " + ...
            "Escape dollar signs where ordinary Markdown behavior " + ...
            "is required." )
        return
    end
end

end % gitlabwarnmath
