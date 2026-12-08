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
%   display blocks, and fenced math blocks. Ordinary code and other excluded
%   Markdown contexts are left for the converter to process.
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

[startPos, endPos, mathType, contentPos] = docmaker.findmath( md );
if isempty( startPos )
    return
end

source = char( md );
numEquations = numel( startPos );
% Use one ID width for the whole document; equal-length tokens cannot
% contain one another as substrings.
tokenWidth = 1 + ceil( log10( numEquations ) );
tokens = generateTokens( md, numEquations, tokenWidth );

outputParts = cell( 1, 2 * numEquations + 1 );
lastPosition = 1;
for ii = 1:numEquations
    outputParts{2*ii - 1} = source(lastPosition:startPos(ii)-1);

    token = tokens{ii};
    % Preserve the exact delimited source for XML restoration after parsing.
    s.(token) = string( source(startPos(ii):endPos(ii)) );
    if nargout > 2 && options.MathMode == "typeset"
        formula = string( source(contentPos{ii}) );
        formula = regexprep( formula, '\r\n|\r', newline() );
        if ismember( source(startPos(ii)), '`~' ) && ...
                strlength( formula ) > 0 && ~endsWith( formula, newline() )
            % Fenced code has a final LF even when its source ends at EOF.
            formula = formula + newline();
        end
        mathInfo.(token) = struct( "type", mathType(ii), "formula", formula );
    end
    outputParts{2*ii} = token;
    lastPosition = endPos(ii) + 1;
end

outputParts{end} = source(lastPosition:end);
md = string( [outputParts{:}] );

end % githubpre

function tokens = generateTokens( md, numEquations, tokenWidth )
%generateTokens  Generate padded, collision-free equation tokens

while true
    tokens = cell( 1, numEquations );
    tokenNumber = 0;
    candidateNumber = 1;
    numberFormat = ['%0', num2str( tokenWidth ), 'd'];

    while tokenNumber < numEquations
        digits = sprintf( numberFormat, candidateNumber );
        if numel( digits ) > tokenWidth
            break
        end

        token = ['DOCMAKER_EQUATION_', digits];
        % Avoid replacing matching literal text when tokens are restored.
        if ~contains( md, string( token ) )
            tokenNumber = tokenNumber + 1;
            tokens{tokenNumber} = token;
        end
        candidateNumber = candidateNumber + 1;
    end

    if tokenNumber == numEquations
        return
    end

    % Widen and regenerate all IDs if source collisions exhaust this width.
    tokenWidth = tokenWidth + 1;
end

end % generateTokens
