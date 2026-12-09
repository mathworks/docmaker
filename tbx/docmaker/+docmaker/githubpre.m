function [md, s, mathInfo] = githubpre( md, options )
%docmaker.githubpre  Preprocess Markdown for GitHub Markdown API
%
%   pmd = docmaker.githubpre(md) preprocesses Markdown md.
%
%   pmd = docmaker.githubpre(md,...,"MathMode",m) also selects how math
%   is handled. For "off", md is unchanged. For "plain" and "typeset",
%   recognized math is replaced with tokens before conversion.
%
%   [pmd,s] = docmaker.githubpre(...) also returns a struct s whose field
%   names are the tokens and whose values are the original math source,
%   including delimiters. Token IDs are zero-padded to the width computed
%   from the total number of equations. Restore the tokens in the converted
%   XML. No tokens are returned when MathMode is "off" or no math is
%   recognized.
%
%   [pmd,s,mathInfo] = docmaker.githubpre(...) also returns a struct with
%   each token's math type and delimiter-free formula. Pass mathInfo to
%   githubpost for typesetting multiline math inside lists and blockquotes.
%   The original source in s is unchanged.
%
%   docmaker.findmath recognizes dollar and dollar-backtick math, dedicated
%   display blocks, and fenced math blocks. Ordinary code and other
%   excluded Markdown contexts are left for the converter to process.
%
%   See also docmaker.apimd2html, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off"
end

s = struct();
mathInfo = struct();
if options.MathMode == "off"
    % Leave Markdown unchanged so the converter applies ordinary semantics.
    return
end

% Shared protection keeps hosted converters on the same recognition rules.
if nargout > 2 && options.MathMode == "typeset"
    [md, s, mathInfo] = docmaker.mathpre( md );
else
    [md, s] = docmaker.mathpre( md );
end

end % githubpre
