# Expanding card

A card that grows into a whole page where it stands, and goes back to its place
when the page is closed or pulled down.

<img src="https://raw.githubusercontent.com/ao307/flutils_store/main/media/expanding_card.gif" width="300" alt="Expanding card">

## Use it

1. In your project's folder, run (the first line is needed only once):

   ```bash
   dart pub global activate -s git https://github.com/ao307/flutils_store.git
   dart pub global run flutils_store:add expanding_card
   ```

   Or copy this folder into your project's `lib/` by hand.
2. Import `expanding_card.dart`.

The page of the video is [`expanding_card_example.dart`](../expanding_card_example.dart): add
`--example` to the second line to get it too.

```dart
import 'package:flutter/material.dart';

import 'expanding_card/expanding_card.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ExpandingCard(
              pageBuilder: (context, close) => Scaffold(
                body: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    const Cover(),
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('The whole story. Pull down to close.'),
                    ),
                    TextButton(onPressed: close, child: const Text('Close')),
                  ],
                ),
              ),
              child: const Cover(),
            ),
          ),
        ),
      ),
    );
  }
}

class Cover extends StatelessWidget {
  const Cover({super.key});

  @override
  Widget build(BuildContext context) {
    return const AspectRatio(
      aspectRatio: 1.2,
      child: ColoredBox(
        color: Colors.indigo,
        child: Center(
          child: Text(
            'The sea',
            style: TextStyle(color: Colors.white, fontSize: 32),
          ),
        ),
      ),
    );
  }
}
```

**Start the page with what the card shows**, at the same proportions, as `Cover`
here. The two then read as one thing that grows.

## From outside

```dart
final card = ExpandingCardController();

card.open();
card.close();
card.isOpen;
```

Its listeners hear when it opens and when it is back. Dispose it when you are
done.

## Options

### ExpandingCard

| Name | Default | What it does |
|---|---|---|
| `child` | required | The card |
| `pageBuilder` | required | The page; its second value closes it |
| `controller` | none | Opens and closes it from outside |
| `style` | `ExpandingCardStyle()` | The look and the feel, below |
| `enabled` | `true` | Whether a tap opens it |
| `rootNavigator` | `true` | Whether the page covers everything, a bottom bar included |
| `onOpened`, `onClosed` | none | The page filled the screen; the card is back |
| `semanticLabel` | the card's text | What a screen reader calls it |

### ExpandingCardStyle

| Name | Default | What it does |
|---|---|---|
| `radius` | `28` | The corners of the card |
| `color` | your theme's surface | What is behind the card and the page |
| `shadow` | none | The shadow of the card |
| `scrimColor` | black, 54% | What darkens the rest of the screen |
| `pressedScale` | `0.97` | How small the card gets under a finger |
| `duration`, `curve` | 560 ms, a fast start | Opening |
| `closeDuration`, `closeCurve` | 440 ms, `easeInOutCubic` | Closing |
| `pullToClose` | `true` | Whether pulling the page down closes it |
| `pullDistance`, `pullVelocity` | `110`, `800` | How far, or how fast, to pull |
| `pulledScale` | `0.82` | How small the page gets while it is pulled |

## Good to know

- The back button and `Navigator.pop` close it too, and a `PopScope` in the page
  can still say no.
- The card is drawn a second time while it travels, over your pages: don't put a
  `GlobalKey` in it, and hand it its data instead of reading a provider that sits
  inside the page.
- If the card is removed while its page is open, the page fades out when closed,
  and `onClosed` is not called.
- With "reduce motion" on in the system, the page opens and closes at once.
