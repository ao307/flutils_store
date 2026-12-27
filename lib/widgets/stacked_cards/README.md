# Stacked cards

A pile of cards: drag the front one away and the next comes forward. A card is
any widget, and a bank card comes ready in the folder.

<img src="https://raw.githubusercontent.com/ao307/flutils_store/main/media/stacked_cards.gif" width="300" alt="Stacked cards">

## Use it

1. In your project's folder, run (the first line is needed only once):

   ```bash
   dart pub global activate -s git https://github.com/ao307/flutils_store.git
   dart pub global run flutils_store:add stacked_cards
   ```

   Or copy this folder into your project's `lib/` by hand.
2. Import `stacked_cards.dart`.

The page of the video is [`stacked_cards_example.dart`](../stacked_cards_example.dart): add
`--example` to the second line to get it too.

```dart
import 'package:flutter/material.dart';

import 'stacked_cards/stacked_cards.dart';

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
            child: StackedCards.children(
              children: const [
                StackedBankCard(
                  bank: 'My Bank',
                  number: '**** 4821',
                  holder: 'Sara Ali',
                  expiry: '08/29',
                  color: Colors.indigo,
                ),
                StackedBankCard(
                  bank: 'Travel',
                  number: '**** 1097',
                  color: Colors.teal,
                ),
                StackedBankCard(
                  bank: 'Savings',
                  number: '**** 3350',
                  color: Colors.deepOrange,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

## With your own cards

Anything goes in: pictures, questions, products, a form. For a long list, build
them on demand:

```dart
StackedCards(
  itemCount: questions.length,
  itemBuilder: (context, index) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(questions[index]),
    ),
  ),
  onSwiped: (index, direction) {
    if (direction == AxisDirection.right) save(questions[index]);
  },
)
```

Each card gets the space it would get alone in the same place, and the pile is
as big as its biggest card.

## From outside

In the `State` of your page:

```dart
late final StackedCardsController cards;

@override
void initState() {
  super.initState();
  cards = StackedCardsController();
}

@override
void dispose() {
  cards.dispose();
  super.dispose();
}
```

Then, from anywhere:

```dart
StackedCards(controller: cards, itemCount: 5, itemBuilder: buildCard);

cards.swipe(AxisDirection.right); // send the front card away
cards.undo();                     // bring it back
cards.jumpTo(3);                  // put an item in front
```

`cards.index`, `cards.canUndo` and `cards.isAttached` say where it stands, and
its listeners hear every change of the front card.

## Options

### StackedCards

| Name | Default | What it does |
|---|---|---|
| `itemCount`, `itemBuilder` | required | The cards; or `StackedCards.children(children: [...])` |
| `controller` | none | Moves the pile from outside |
| `style` | `StackedCardsStyle()` | The look and the feel, below |
| `directions` | left and right | Where a card can be dragged to: any of the four ways |
| `loop` | `true` | A card that left goes to the back |
| `enabled` | `true` | Whether the front card can be dragged |
| `initialIndex` | `0` | The item in front at the start |
| `overlayBuilder` | none | Draws over the card while it is dragged, such as a tick or a cross |
| `empty` | nothing | What is left when the last card has gone |
| `onSwiped` | none | A card was sent away: its index and the way it went |
| `onChanged` | none | Another card is in front: its index, or null |
| `onFinished` | none | The last card was sent away, with `loop: false` |

### StackedCardsStyle

| Name | Default | What it does |
|---|---|---|
| `visibleCount` | `3` | How many cards show |
| `peek` | `Offset(0, -16)` | How far, and to which side, the cards behind stick out |
| `scaleStep` | `0.06` | How much smaller each card behind is |
| `fadeStep` | `0` | How much more transparent each card behind is |
| `fanStep` | `0` | How much each card behind is turned, in radians |
| `alignment` | `Alignment.center` | Where cards of different sizes line up |
| `maxTilt` | `0.22` | How far a dragged card turns, in radians |
| `swipeDistance` | `0.3` | The share of the card to drag before it leaves |
| `swipeVelocity` | `700` | The speed of a flick that sends it away, in pixels a second |
| `duration`, `curve` | 380 ms, `easeOutCubic` | A card leaving, and the pile coming forward |
| `returnDuration`, `returnCurve` | 450 ms, `easeOutBack` | A card coming back |

### StackedBankCard

| Name | Default | What it does |
|---|---|---|
| `bank`, `number` | required | The name and the last digits |
| `holder`, `expiry` | none | The line at the bottom |
| `color` | your theme's primary | The colour at the top |
| `endColor` | a deeper `color` | The colour at the bottom |
| `textColor` | white or near black | The texts; without it, the card's colours are adjusted when needed so they stay readable |
| `logo` | contactless waves | Any widget in the top corner |
| `radius`, `padding`, `shadow` | `22`, `22`, `true` | The shape of the card |

It keeps its own colours in light and dark, as a real card does.

## Good to know

- The list can change at any time and the front card stays. Removing each item
  as it is swiped works by itself; after removing others, call `jumpTo`.
- A screen reader moves the pile with its scroll gestures.
- In a dialog, put `StackedBankCard` in a `SizedBox` with a width.
- A card on its way out is drawn over the page around it. Inside something that
  clips, such as a narrow list, it is cut at that edge.
- With "reduce motion" on in the system, cards change places at once.
- With `loop` on, one item can be on two cards for a moment: don't give a card
  a `GlobalKey`.
