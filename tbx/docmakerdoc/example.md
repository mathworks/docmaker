# A complete example

This example shows how to build a two-page MATLAB toolbox guide. The landing page includes an emoji shortcode and a table with a link to a second page. The second page includes typeset inline math and a syntax-highlighted MATLAB code block with text and a plot as output. A table of contents lists both pages in MATLAB Help.

## Source files

Create three files in an empty folder.

`index.md` is the landing page.

```markdown
# Getting started

Welcome to Signals Toolbox! :wave:

| Page | What you’ll see |
| --- | --- |
| [Sine wave](sine.md) | An equation and a MATLAB plot |
```

`sine.md` is another page.

````markdown
# Sine wave

The sine function $y = \sin(x)$ repeats every $2\pi$ radians.

```matlab
x = linspace(0,4*pi,101);
y = sin(x);
figure;
plot(x,y)
fprintf("Plotted %d points over two periods.\n",numel(x));
```

[Back to Getting started](index.md)
````

`helptoc.md` is the table of contents.

```markdown
# Signals Toolbox

* [Getting started](index.md)
  * [Sine wave](sine.md)
```

## Build the example

`cd` to the example folder and run these commands.

```matlab
html = docconvert(["index.md","sine.md"],"MathMode","typeset");
docrun(html)
docindex(pwd) 
```

## View the example

Open the MATLAB documentation using `doc`, navigate to "Supplemental Software", and select "Signals Toolbox".

You can also view the output directly in a browser by opening `index.html`.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [build](automation.md) :factory: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2027
