function [md, s] = cmarkpre( md, options )
%CMARKPRE - Prepare Markdown for native cmark-gfm conversion
%   PMD = CMARKPRE(MD) returns MD unchanged. Math recognition takes place
%   inside the cmark-gfm parser.
%
%   PMD = CMARKPRE(MD,...,MathMode=M) also accepts the selected math mode.
%   All modes leave the source unchanged.
%
%   [PMD,S] = CMARKPRE(...) also returns an empty conversion-state struct.
%
%   See also cmarkpost, md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off" %#ok<INUSA>
end

% Keep the converter preprocessing interface; recognition is native.
s = struct();

end % cmarkpre
