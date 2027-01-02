# :point_right: `uix.TabPanel`

Arrange contents in a panel with tabs for selecting which is visible

## Description

`uix.TabPanel` displays one child at a time. Select a tab to show its contents.

## Syntax

`g = uix.TabPanel()` creates a new, default, *unparented* tab panel.

`g = uix.TabPanel(p1,v1,...)` also sets one or more property values.

## Properties

| Property | Value | Description |
| --- | --- | --- |
| `BackgroundColor` | [color](https://www.mathworks.com/help/matlab/creating_plots/specify-plot-colors.html) | Background color |
| `Contents` | graphics vector | Children in tab order |
| `Padding` | positive integer | Space around contents, in pixels |
| `Parent` | figure, panel, [etc.](https://www.mathworks.com/help/matlab/ref/matlab.ui.container.panel-properties.html#mw_e4809363-1f35-4bc7-89f8-36ed9cccb017) | Parent figure or container |
| `Position` | `[left bottom width height]` | Position within parent figure or container, in `Units` |
| `Units` | `normalized`, `pixels`, [etc.](https://www.mathworks.com/help/matlab/ref/matlab.ui.container.panel-properties.html#bub8wap-1_sep_shared-Position) | Position units; default is `normalized` |
| `Visible` | `on` or `off` | Visibility; default is `on` |

plus other [container properties](https://www.mathworks.com/help/matlab/ref/matlab.ui.container.panel-properties.html):

* Interactivity: `ContextMenu`
* Callbacks: `SizeChangedFcn`, `ButtonDownFcn`, `CreateFcn`, `DeleteFcn`
* Callback execution control: `Interruptible`, `BusyAction`, `BeingDeleted`, `HitTest`
* Parent/child: `Children`, `HandleVisibility`
* Identifiers: `Type`, `Tag`, `UserData`

### :warning: Deprecated

| Property | Value | Description | Recommendation |
| --- | --- | --- | --- |
| `FontAngle` | `normal` or `italic` | Tab title font angle | `normal`, as per `uitab`, from version 2.4 |
| `FontName` | string | Tab title font name | `MS Sans Serif`, as per `uitab`, from version 2.4 |
| `FontSize` | positive integer | Tab title font size, in `FontUnits` | Not supportable in a `uitab`-backed implementation; removed in version 2.4 |
| `FontUnits` | `points`, `pixels`, [etc.](https://www.mathworks.com/help/matlab/ref/matlab.ui.control.uicontrol-properties.html#bt6ck7c-1_sep_shared-FontUnits) | Tab title font units | Not supportable in a `uitab`-backed implementation; removed in version 2.4 |
| `FontWeight` | `normal` or `bold` | Tab title font weight | Not supportable in a `uitab`-backed implementation; removed in version 2.4 |
| `HighlightColor` | [color](https://www.mathworks.com/help/matlab/creating_plots/specify-plot-colors.html) | Border highlight color | Was one entry per child; now one entry for all |
| `ShadowColor` | [color](https://www.mathworks.com/help/matlab/creating_plots/specify-plot-colors.html) | Border shadow color | Was one entry per child; now one entry for all |
| `TabWidth` | double | Tab width, in pixels | Was one entry per child; now one entry for all |

## Examples

```matlab
f = figure();
p = uix.TabPanel('Parent',f,'Padding',5);
uicontrol('Parent',p,'Background','r');
uicontrol('Parent',p,'Background','b');
uicontrol('Parent',p,'Background','g');
p.TabTitles = {'Red','Blue','Green'};
p.Selection = 2;
```

## See also

:symbols: [Grid](Grid.md)

:copyright: 2009-2027 [The MathWorks, Inc.](https://www.mathworks.com/services/consulting.html)
