# Slide to confirm

A button that is slid, not tapped, for what should never happen by accident. It
loads while your work runs, then ends with a tick, or shakes and goes back.

<img src="https://raw.githubusercontent.com/ao307/flutils_store/main/media/slide_to_confirm.gif" width="300" alt="Slide to confirm">

## Use it

1. In your project's folder, run (the first line is needed only once):

   ```bash
   dart pub global activate -s git https://github.com/ao307/flutils_store.git
   dart pub global run flutils_store:add slide_to_confirm
   ```

   Or copy this folder into your project's `lib/` by hand.
2. Import `slide_to_confirm.dart`.

The page of the video is [`slide_to_confirm_example.dart`](../slide_to_confirm_example.dart): add
`--example` to the second line to get it too.

```dart
import 'package:flutter/material.dart';

import 'slide_to_confirm/slide_to_confirm.dart';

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
            child: SlideToConfirm(
              label: const Text('Slide to pay'),
              successLabel: const Text('Paid'),
              onConfirmed: () => Future.delayed(const Duration(seconds: 2)),
            ),
          ),
        ),
      ),
    );
  }
}
```

## Your own work

`onConfirmed` is where you call your server. The button loads until it ends. If
it throws, the button goes back to the start and `onFailed` gets the error:

```dart
SlideToConfirm(
  label: const Text('Slide to delete'),
  thumb: const Icon(Icons.delete_outline),
  style: const SlideToConfirmStyle(trackColor: Colors.red),
  onConfirmed: () => api.deleteAccount(),
  onFailed: (error, stackTrace) => showMessage('Try again'),
  onFinished: () => Navigator.of(context).pop(),
)
```

## From outside

In the `State` of your page:

```dart
late final SlideToConfirmController slider;

@override
void initState() {
  super.initState();
  slider = SlideToConfirmController();
}

@override
void dispose() {
  slider.dispose();
  super.dispose();
}
```

Then, from anywhere:

```dart
slider.confirm(); // slides by itself
slider.reset();   // back to the start
slider.status;    // idle, loading or success
```

Its listeners hear every change of `status`.

## Options

### SlideToConfirm

| Name | Default | What it does |
|---|---|---|
| `label` | required | What it asks for |
| `onConfirmed` | required | The work to do; null disables the button |
| `successLabel` | none | What it says when done; without it, it stays a circle with a tick |
| `thumb` | an arrow | What is on the part that is dragged |
| `controller` | none | Moves it from outside |
| `style` | `SlideToConfirmStyle()` | The look and the feel, below |
| `onFinished` | none | The tick has been drawn: time to leave the page |
| `onFailed` | none | What `onConfirmed` threw; without it, Flutter reports it |
| `onProgress` | none | How far it is slid, 0 to 1 |
| `resetAfter` | never | How long to show the tick before starting over |
| `loadingSemanticLabel` | none | What a screen reader says while it loads |
| `haptics` | `true` | A small knock when confirmed |

### SlideToConfirmStyle

| Name | Default | What it does |
|---|---|---|
| `trackColor` | your theme's primary | The button |
| `foregroundColor` | your theme's onPrimary | The label and the loading ring |
| `fillColor` | a light tint | What the thumb leaves behind it |
| `thumbColor`, `thumbIconColor` | the two above, swapped | The thumb and its icon |
| `successColor`, `onSuccessColor` | green, white | The button when done |
| `textStyle` | your theme's titleMedium | The labels |
| `thumbSize`, `padding` | `52`, `6` | The thumb, and the space around it |
| `radius` | fully round | The corners |
| `loaderWidth` | `3` | The thickness of the loading ring |
| `confirmAt` | `0.85` | How far to slide before letting go confirms |
| `shimmer`, `shimmerDuration` | `true`, 2.4 s | The shine over the label |
| `morphDuration`, `morphCurve` | 420 ms, `easeInOutCubic` | Closing into a circle and opening |
| `returnDuration`, `returnCurve` | 420 ms, `easeOutCubic` | The thumb going back |
| `minLoading` | 900 ms | The least time the loading shows |

## Good to know

- A tap only nudges the thumb. A screen reader or the Enter key confirms at
  once, since they cannot slide.
- The shine never stops, so in your widget tests use `pump(duration)` instead of
  `pumpAndSettle()`, or turn `shimmer` off.
