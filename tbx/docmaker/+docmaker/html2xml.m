function doc = html2xml( html )
%docmaker.html2xml  Convert HTML output to an XML DOM document
%
%   doc = docmaker.html2xml(html) converts HTML output to an XML DOM
%   document, closing void elements so the HTML can be parsed as XML.
%
%   See also: docconvert, docmaker.md2xml

%   Copyright 2026-2027 The MathWorks, Inc.

arguments
    html (1,1) string
end

html = strtrim( html );

% Close HTML void elements to make the response valid XML
html = docmaker.closetags( html, "img" );
html = docmaker.closetags( html, "hr" );
html = docmaker.closetags( html, "br" );
html = docmaker.closetags( html, "input" );

parser = matlab.io.xml.dom.Parser();
doc = parser.parseString( "<div>" + html + "</div>" );
doc.XMLStandalone = true;

end % html2xml
