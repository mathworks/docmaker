function replacelinks( doc, old, new )
%docmaker.replacelinks  Replace links in XML document
%
%   docmaker.replacelinks(doc,o,n) replaces link extensions o with n in
%   the XML document doc.
%
%   For example, replace Markdown links with HTML links using:
%      docmaker.replacelinks(doc,".md",".html")

%   Copyright 2024-2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    old (1,1) string
    new (1,1) string
end

anchors = doc.getElementsByTagName( "a" );
for ii = 1:anchors.Length
    a = anchors.node( ii );
    if a.hasAttribute( "href" )
        href = matlab.net.URI( a.getAttribute( "href" ), "literal" );
        path = href.EncodedPath;
        if endsWith( path, old, "IgnoreCase", true )
            path = extractBefore( path, ...
                1 + strlength( path ) - strlength( old ) ) + new;
            href.EncodedPath = path;
            a.setAttribute( "href", string( href ) )
        end
    end
end

end % replacelinks
