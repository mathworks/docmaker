function [md, token, source, content, mathType] = mathpre( md )
%docmaker.mathpre  Protect mathematical expressions before conversion
%
%   pmd = docmaker.mathpre(md) replaces mathematical expressions recognized
%   by docmaker.findmath with collision-free tokens.
%
%   [pmd,token,source,content,mathType] = docmaker.mathpre(md) also returns
%   four N-by-1 string arrays, one value per recognized expression. source
%   is the original Markdown source, including delimiters and container
%   prefixes. content is the delimiter-free math text, with line endings
%   normalized to LF and a final LF added to nonempty fenced formulas.
%   mathType is "inline" or "display". token is the collision-free
%   replacement inserted into pmd. Pass these outputs to docmaker.mathpost
%   to restore the expressions in converted XML.
%
%   See also docmaker.findmath, docmaker.mathpost

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

token = strings( 0, 1 );
source = strings( 0, 1 );
content = strings( 0, 1 );
mathType = strings( 0, 1 );
[range, foundContent, foundMathType] = docmaker.findmath( md );
if isempty( range )
    return
end

sourceText = char( md );
numEquations = size( range, 1 );
% Use one ID width for the whole document; equal-length tokens cannot
% contain one another as substrings.
tokenWidth = 1 + ceil( log10( numEquations ) );
tokens = generateTokens( md, numEquations, tokenWidth );

outputParts = cell( 1, 2 * numEquations + 1 );
source = strings( numEquations, 1 );
content = strings( numEquations, 1 );
mathType = foundMathType;
token = string( tokens(:) );
lastPosition = 1;
for ii = 1:numEquations
    first = range(ii, 1);
    last = range(ii, 2);
    outputParts{2*ii - 1} = sourceText(lastPosition:first-1);

    tokenText = tokens{ii};
    equation = regexprep( foundContent(ii), '\r\n|\r', newline() );
    if ismember( sourceText(first), '`~' ) && ...
            strlength( equation ) > 0 && ~endsWith( equation, newline() )
        % Fenced code has a final LF even when its source ends at EOF.
        equation = equation + newline();
    end
    source(ii) = string( sourceText(first:last) );
    content(ii) = equation;
    outputParts{2*ii} = tokenText;
    lastPosition = last + 1;
end

outputParts{end} = sourceText(lastPosition:end);
md = string( [outputParts{:}] );

end % mathpre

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
