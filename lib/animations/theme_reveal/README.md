# Theme reveal

A light/dark switch: the sun turns into a moon, and the new theme spreads over
the whole screen from the button.

<img src="https://raw.githubusercontent.com/ao307/flutils_store/main/media/theme_reveal.gif" width="300" alt="Theme reveal">

## Use it

1. In your project's folder, run (the first line is needed only once):

   ```bash
   dart pub global activate -s git https://github.com/ao307/flutils_store.git
   dart pub global run flutils_store:add theme_reveal
   ```

   Or copy this folder into your project's `lib/` by hand.
2. Import `theme_reveal.dart`.

The page of the video is [`theme_reveal_example.dart`](../theme_reveal_example.dart): add
`--example` to the second line to get it too.

```dart
import 'package:flutter/material.dart';

import 'theme_reveal/theme_reveal.dart';

void main() => runApp(
  // Once, above the app; it keeps the mode itself.
  ThemeReveal.app(
    builder: (mode) => MaterialApp(
      themeMode: mode,
      // Flutter's own fade would mix with the reveal.
      themeAnimationDuration: Duration.zero,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Theme reveal'),
          actions: const [ThemeRevealButton()],
        ),
      ),
    ),
  ),
);
```

The folder does not save the choice: keep it wherever your app keeps its
settings.

## Your own icon

Two widgets that take turns, of any kind:

```dart
ThemeRevealButton(
  lightIcon: const Icon(Icons.wb_sunny),
  darkIcon: const Icon(Icons.nightlight),
)
```

Or draw every moment yourself, from `0` (light) to `1` (dark):

```dart
ThemeRevealButton(
  iconBuilder: (context, moon) => Transform.rotate(
    angle: moon * 3.14,
    child: const Icon(Icons.contrast),
  ),
)
```

## From any widget

A switch, a list row, a picture: anything can start the change. It spreads from the widget whose `context`
you pass:

```dart
class DarkRow extends StatelessWidget {
  const DarkRow({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    title: const Text('Go dark'),
    onTap: () => ThemeReveal.setMode(context, ThemeMode.dark),
  );
}
```

That `context` must be inside `ThemeReveal`: the one of the widget that builds
`MaterialApp` is above it, and the theme would change with no animation.

`change` must switch the theme straight away. The returned future completes
when the reveal ends.

## Options

### ThemeReveal

| Name | Default | What it does |
|---|---|---|
| `builder` | required in `.app` | Builds the app in the mode it is given |
| `initialMode` | the phone's | The mode the app starts in |
| `onChanged` | none | The new mode, for example to save it |
| `child` | required without `.app` | What changes theme, when you keep the mode yourself |
| `style` | `ThemeRevealStyle()` | The motion of every change |

### ThemeRevealButton

| Name | Default | What it does |
|---|---|---|
| `onChanged` | none | The new mode; needed only without `ThemeReveal.app` |
| `lightIcon`, `darkIcon` | the sun and the moon | Your own icons, given together |
| `iconBuilder` | none | Your own icon at any moment of the change |
| `size` | `24` | The size of the icon |
| `color` | your theme's | The colour of the icon |
| `buttonStyle` | your theme's | Background, border, shape and padding, from `IconButton.styleFrom` |
| `tooltip` | none | The hint and the screen reader's label |
| `style` | from `ThemeReveal` | The motion of this button's change |
| `onCompleted` | none | Called when the new theme covers the screen |

### ThemeRevealStyle

| Name | Default | What it does |
|---|---|---|
| `duration` | 650 ms | How long the new theme takes to cover the screen |
| `curve` | `Curves.easeInOutCubic` | The pace of the growth |
| `shape` | `ThemeRevealStyle.circle` | `circle`, `diamond`, `star`, or your own `Path Function(Offset center, double radius)` |
| `from` | `Alignment.center` | The starting point inside the button |

### ThemeReveal.run

| Name | Default | What it does |
|---|---|---|
| `context` | required | The widget to start from |
| `change` | required | Your code that switches the theme |
| `style` | from `ThemeReveal` | The motion of this change |

`ThemeRevealIcon(moon: 0…1)` is the sun/moon alone, to drive as you like.

## When you keep the mode yourself

In a cubit or a provider, for example: put the reveal inside the app, and take
the new mode from the button.

```dart
MaterialApp(
  themeMode: mode,
  theme: ThemeData.light(),
  darkTheme: ThemeData.dark(),
  // Flutter's own fade would mix with the reveal.
  themeAnimationDuration: Duration.zero,
  builder: (context, child) => ThemeReveal(child: child!),
  home: const HomePage(), // with ThemeRevealButton(onChanged: saveMode)
)
```

## Good to know

- With "reduce motion" on in the system, the theme changes at once.
- The page stays live during the reveal: it can be tapped and scrolled.
