function [md, s, mathInfo] = mathpre( md )
%docmaker.mathpre  Protect mathematical expressions before conversion
%
%   pmd = docmaker.mathpre(md) replaces mathematical expressions recognized
%   by docmaker.findmath with collision-free tokens.
%
%   [pmd,s] = docmaker.mathpre(md) also returns a struct whose field names
%   are tokens and whose values are the exact original math source,
%   including delimiters and Markdown container prefixes. Restore these
%   tokens in the converted XML with docmaker.mathpost.
%
%   [pmd,s,mathInfo] = docmaker.mathpre(md) also returns a struct with
%   each token's math type and delimiter-free formula. Formula line
%   endings are normalized to LF, and nonempty fenced formulas have a
%   final LF. Pass mathInfo to docmaker.mathpost for typesetting.
%
%   See also docmaker.findmath, docmaker.mathpost

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

s = struct();
mathInfo = struct();
[range, content, mathType] = docmaker.findmath( md );
if isempty( range )
    return
end

source = char( md );
numEquations = size( range, 1 );
% Use one ID width for the whole document; equal-length tokens cannot
% contain one another as substrings.
tokenWidth = 1 + ceil( log10( numEquations ) );
tokens = generateTokens( md, numEquations, tokenWidth );

outputParts = cell( 1, 2 * numEquations + 1 );
lastPosition = 1;
for ii = 1:numEquations
    first = range(ii, 1);
    last = range(ii, 2);
    outputParts{2*ii - 1} = source(lastPosition:first-1);

    token = tokens{ii};
    % Preserve the exact delimited source for XML restoration after parsing.
    s.(token) = string( source(first:last) );
    if nargout > 2
        formula = content(ii);
        formula = regexprep( formula, '\r\n|\r', newline() );
        if ismember( source(first), '`~' ) && ...
                strlength( formula ) > 0 && ~endsWith( formula, newline() )
            % Fenced code has a final LF even when its source ends at EOF.
            formula = formula + newline();
        end
        mathInfo.(token) = struct( "type", mathType(ii), "formula", formula );
    end
    outputParts{2*ii} = token;
    lastPosition = last + 1;
end

outputParts{end} = source(lastPosition:end);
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
