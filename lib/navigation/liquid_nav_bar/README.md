# Liquid navigation bar

A bottom bar whose edge flows around the chosen icon: the drop sinks into the
bar, slides along, and rises under the next one.

<img src="https://raw.githubusercontent.com/ao307/flutils_store/main/media/liquid_nav_bar.gif" width="300" alt="Liquid navigation bar">

## Use it

1. In your project's folder, run (the first line is needed only once):

   ```bash
   dart pub global activate -s git https://github.com/ao307/flutils_store.git
   dart pub global run flutils_store:add liquid_nav_bar
   ```

   Or copy this folder into your project's `lib/` by hand.
2. Import `liquid_nav_bar.dart`.

The page of the video is [`liquid_nav_bar_example.dart`](../liquid_nav_bar_example.dart): add
`--example` to the second line to get it too.

Give it the items, each with its page. That is all:

```dart
import 'package:flutter/material.dart';

import 'liquid_nav_bar/liquid_nav_bar.dart';

void main() => runApp(
  const MaterialApp(
    home: LiquidNavBar(
      items: [
        LiquidNavItem(
          icon: Icon(Icons.home_outlined),
          label: 'Home',
          page: Center(child: Text('Home')),
        ),
        LiquidNavItem(
          icon: Icon(Icons.mail_outline),
          label: 'Mail',
          badge: 3,
          color: Colors.teal,
          page: Center(child: Text('Mail')),
        ),
        LiquidNavItem(
          icon: Icon(Icons.person_outline),
          label: 'Me',
          dot: true,
          color: Colors.pink,
          page: Center(child: Text('Me')),
        ),
      ],
    ),
  ),
);
```

It remembers the chosen item, fades between the pages, keeps each one as it was
left, builds a page only when it is first opened, and turns the drop from one
item's colour into the next. A second tap on an item takes its list to the top.

## With your own pages

When something else changes the pages, such as a router, leave `page` out, and
it is only the bar:

```dart
Scaffold(
  extendBody: true, // the page shows around the floating bar
  body: pages[index],
  bottomNavigationBar: LiquidNavBar(
    currentIndex: index,
    onChanged: (next) => setState(() => index = next),
    items: items,
  ),
)
```

## Edge to edge

By default the bar floats. For one that touches the edge of the screen:

```dart
style: const LiquidNavStyle(margin: EdgeInsets.zero, radius: 0),
```

## Options

### LiquidNavBar

| Name | Default | What it does |
|---|---|---|
| `items` | required | The places to go |
| `initialIndex` | `0` | The one that is open at first |
| `currentIndex` | kept by the bar | The chosen one, when you keep it yourself |
| `onChanged` | none | Another item was tapped |
| `onReselected` | none | The chosen item was tapped again |
| `appBar` | none | A bar at the top, over every page |
| `style` | `LiquidNavStyle()` | The look and the feel, below |

### LiquidNavItem

| Name | Default | What it does |
|---|---|---|
| `icon`, `label` | required | What it shows, and its name |
| `page` | none | What opens for it |
| `color` | the style's `dropColor` | The drop while it is chosen |
| `badge` | none | A count on the corner; 0 shows nothing |
| `dot` | `false` | A dot on the corner, with no count |
| `badgeWidget` | none | Anything of your own on the corner |
| `activeIcon` | `icon` | The icon on the drop |

### LiquidNavStyle

| Name | Default | What it does |
|---|---|---|
| `barColor`, `borderColor`, `shadowColor` | your theme | The bar |
| `dropColor`, `activeIconColor` | primary, onPrimary | The drop and the icon on it; on an item's own `color` the icon is white or near black |
| `iconColor`, `labelColor`, `labelStyle` | your theme | The other icons, and the names |
| `labels` | `selected` | Which names show: `selected`, `all` or `none` |
| `maxWidth` | 480 when it floats | The widest it gets, in the middle of a wide screen |
| `margin` | 16 at the sides, 12 below | The space around the bar |
| `radius` | `28` | The corners |
| `sidePadding` | `14` | The space before the first item and after the last |
| `minHeight` | `66` | The least height; large text makes it taller |
| `dropSize`, `dropGap`, `dropRise` | `52`, `7`, `6` | The drop, the space around it, and how far up it sits |
| `glow` | `true` | Whether the drop lights what is under it |
| `iconSize` | `24` | The icons |
| `pageDuration` | 420 ms | One page fading into another |
| `duration`, `curve` | 620 ms, `easeInOutCubic` | The way from one item to another |

## Good to know

- The bar floats over its pages. A `SafeArea`, and a list without a `padding` of
  its own, end clear of it by themselves; to a list with one, add
  `MediaQuery.paddingOf(context).bottom`.
- When items come, go or change places while the app runs, give each `page` a
  `key`, and it keeps its state wherever it moves.
- With your own pages, the top of the drop is drawn over the page, about half its
  size above the bar: keep that much clear at the bottom.
- With "reduce motion" on in the system, the drop changes place at once.
