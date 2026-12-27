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

```dart
import 'package:flutter/material.dart';

import 'liquid_nav_bar/liquid_nav_bar.dart';

void main() => runApp(const MaterialApp(home: Home()));

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Center(child: Text('Page $_page')),
      bottomNavigationBar: LiquidNavBar(
        currentIndex: _page,
        onChanged: (index) => setState(() => _page = index),
        items: const [
          LiquidNavItem(icon: Icon(Icons.home_outlined), label: 'Home'),
          LiquidNavItem(icon: Icon(Icons.search), label: 'Search'),
          LiquidNavItem(
            icon: Icon(Icons.notifications_none),
            activeIcon: Icon(Icons.notifications),
            label: 'News',
            badge: Badge(),
          ),
          LiquidNavItem(icon: Icon(Icons.person_outline), label: 'Me'),
        ],
      ),
    );
  }
}
```

`extendBody: true` lets the page show around the floating bar.

## Edge to edge

By default the bar floats. For one that touches the edge of the screen:

```dart
style: const LiquidNavStyle(margin: EdgeInsets.zero, radius: 0),
```

## Options

### LiquidNavBar

| Name | Default | What it does |
|---|---|---|
| `items` | required | The places to go: `icon`, `label`, `activeIcon`, `badge` |
| `currentIndex` | required | The chosen one; change it and the drop goes there |
| `onChanged` | required | Another item was tapped |
| `onReselected` | none | The chosen item was tapped again |
| `style` | `LiquidNavStyle()` | The look and the feel, below |

### LiquidNavStyle

| Name | Default | What it does |
|---|---|---|
| `barColor`, `borderColor`, `shadowColor` | your theme | The bar |
| `dropColor`, `activeIconColor` | primary, onPrimary | The drop and the icon on it |
| `iconColor`, `labelColor`, `labelStyle` | your theme | The other icons, and the names |
| `labels` | `selected` | Which names show: `selected`, `all` or `none` |
| `margin` | 16 at the sides, 12 below | The space around the bar |
| `radius` | `28` | The corners |
| `sidePadding` | `14` | The space before the first item and after the last |
| `minHeight` | `66` | The least height; large text makes it taller |
| `dropSize`, `dropGap`, `dropRise` | `52`, `7`, `6` | The drop, the space around it, and how far up it sits |
| `glow` | `true` | Whether the drop lights what is under it |
| `iconSize` | `24` | The icons |
| `duration`, `curve` | 620 ms, `easeInOutCubic` | The way from one item to another |

## Good to know

- The top of the drop is drawn over the page, about half its size above the bar:
  keep that much clear at the bottom of what you put there.
- With "reduce motion" on in the system, the drop changes place at once.
