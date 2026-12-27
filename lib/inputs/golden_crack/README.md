# Golden crack

A field that cracks like pottery when something is wrong, and is mended with
gold when it is put right, as in the Japanese art of kintsugi.

<img src="https://raw.githubusercontent.com/ao307/flutils_store/main/media/golden_crack.gif" width="300" alt="Golden crack">

## Use it

1. In your project's folder, run (the first line is needed only once):

   ```bash
   dart pub global activate -s git https://github.com/ao307/flutils_store.git
   dart pub global run flutils_store:add golden_crack
   ```

   Or copy this folder into your project's `lib/` by hand.
2. Import `golden_crack.dart`.

The page of the video is [`golden_crack_example.dart`](../golden_crack_example.dart): add
`--example` to the second line to get it too.

```dart
import 'package:flutter/material.dart';

import 'golden_crack/golden_crack.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GoldenCrack.field(
            hint: 'Type 2468',
            check: (text) => text == '2468',
          ),
        ),
      ),
    ),
  ),
);
```

`check` can also ask a server: `check: (text) => api.isRight(text)`. The button
in the field waits with it.

For a code of a known length, it is checked by itself with the last digit, and
only digits can be written, also when something is pasted:

```dart
GoldenCrack.field(
  length: 4,
  digitsOnly: true,
  check: (text) => text == '2468',
)
```

To check it from anywhere, such as a button of the page or a tap on a picture,
make a controller in the `State` of your page:

```dart
late final GoldenCrackController door;

@override
void initState() {
  super.initState();
  door = GoldenCrackController();
}

@override
void dispose() {
  door.dispose();
  super.dispose();
}
```

Then, from anywhere:

```dart
GoldenCrack.field(
  controller: door,
  showButton: false,
  check: (text) => text == '2468',
)

door.submit();   // checks what is written, and gives the answer
door.reset();    // empty and whole again
door.status;     // whole, broken or mended
door.isChecking; // waiting for a slow answer
```

Around anything else, give it a `child` and tell it what to show:

```dart
GoldenCrack(
  status: failed ? GoldenCrackStatus.broken : GoldenCrackStatus.whole,
  child: const Padding(
    padding: EdgeInsets.all(20),
    child: Text('Table for two'),
  ),
)
```

It is only the surface: put any field, card or button on it, without a
background of its own. The background and borders that your theme gives to text
fields are left out by themselves. What is on it stays whole, so it can be typed
in while broken.

## Options

### GoldenCrack

| Name | Default | What it does |
|---|---|---|
| `check` | required in `.field` | Whether the text is right; it can take its time |
| `hint` | none | What the empty field asks for |
| `wrongText`, `rightText` | none | What is said under the field |
| `onRight` | none | The text was right |
| `controller` | none | Checks and empties it from anywhere |
| `length` | any | How long the text is; it is checked by itself once full |
| `digitsOnly` | `false` | Only digits, written as 0 to 9 from any keyboard |
| `inputFormatters` | none | Rules of your own for what can be written |
| `showButton` | `true` | The button in the field |
| `textController`, `keyboardType`, `obscureText`, `textStyle` | as in a `TextField` | The text |
| `submitLabel` | "Continue", in the app's language | What a screen reader calls the button |
| `child` | required without `.field` | What sits on the surface |
| `status` | `whole` | `whole`, `broken` or `mended`; a change is animated |
| `style` | `GoldenCrackStyle()` | The look and the speed, below |
| `hit` | `AlignmentDirectional(0.5, -0.15)`; `0.2` across in `.field` | Where it is hit; the cracks start there |
| `seed` | `4` | Another number, other cracks |
| `haptics` | `true` | The phone knocks as it breaks |
| `onSettled` | none | The move to a new status has ended |

### GoldenCrackStyle

| Name | Default | What it does |
|---|---|---|
| `color` | your theme's `surfaceContainerHigh` | The surface |
| `brokenColor` | your theme's `errorContainer`, or a redder `color` | The surface while broken |
| `edgeColor` | a light tint | The line around the pieces |
| `gold` | five golds | The colours that run through the gold, two or more |
| `goldEdge` | brown | The line that lifts the gold off a light surface |
| `shadow` | none | Shadows under the surface |
| `radius` | `22` | The corners |
| `cracks` | `7` | How many cracks, 3 to 16 |
| `gap` | `3.5` | How far the pieces move away |
| `tilt` | `0.012` | The most a piece turns, in radians |
| `seamWidth` | `3` | The width of the gold where the cracks meet |
| `breakDuration` | 620 ms | The cracks running, and the pieces coming apart |
| `mendDuration` | 1500 ms | Closing, and the gold running in |

## Good to know

- Colour and cracks are not enough for everyone: say what is wrong in words
  too, with `wrongText`.
- Give each field of a form its own `seed`, or they all break the same way.
- The pieces move up to `gap` outside the box: leave that much room around it.
- With "reduce motion" on in the system, it changes at once.
