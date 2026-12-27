# Stitched frame

Progress as sewing: a needle stitches a card on as the work moves forward, the
thread comes out when it fails, and it is tied in a bow when it is done.

<img src="https://raw.githubusercontent.com/ao307/flutils_store/main/media/stitched_frame.gif" width="300" alt="Stitched frame">

## Use it

1. In your project's folder, run (the first line is needed only once):

   ```bash
   dart pub global activate -s git https://github.com/ao307/flutils_store.git
   dart pub global run flutils_store:add stitched_frame
   ```

   Or copy this folder into your project's `lib/` by hand.
2. Import `stitched_frame.dart`.

The page of the video is [`stitched_frame_example.dart`](../stitched_frame_example.dart): add
`--example` to the second line to get it too.

```dart
import 'package:flutter/material.dart';

import 'stitched_frame/stitched_frame.dart';

void main() => runApp(const MaterialApp(home: MyPage()));

class MyPage extends StatefulWidget {
  const MyPage({super.key});

  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  double _progress = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: StitchedFrame(
          progress: _progress,
          child: const Padding(
            padding: EdgeInsets.all(48),
            child: Text('Sending your photos'),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => _progress = _progress == 1 ? 0 : 1),
        child: const Icon(Icons.play_arrow),
      ),
    );
  }
}
```

Give it the progress of your work, from 0 to 1, as often as you like: the needle
goes there at its own pace. When the work fails, give it 0.

## Options

### StitchedFrame

| Name | Default | What it does |
|---|---|---|
| `progress` | required | How much is done, 0 to 1 |
| `child` | required | What is on the cloth |
| `style` | `StitchedFrameStyle()` | The look and the speed, below |
| `semanticLabel` | none | What a screen reader calls the progress |
| `onProgress` | none | How much is really sewn, as the needle moves |
| `onStitched` | none | The seam is closed and the bow is tied |
| `onUnravelled` | none | The thread is all out after going back to 0 |

### StitchedFrameStyle

| Name | Default | What it does |
|---|---|---|
| `color` | your theme's `surfaceContainerHigh` | The cloth |
| `threadColor` | your theme's primary | The thread |
| `needleColor` | steel | The needle |
| `shadow` | none | Shadows under the cloth |
| `radius` | `28` | The corners |
| `inset` | `14` | How far in from the edge the seam runs |
| `stitch`, `gap` | `15`, `8` | The length of a stitch and the space after it |
| `threadWidth` | `4` | The thickness of the thread |
| `slant` | `0.14` | How far a stitch leans, in radians; 0 looks machine made |
| `needleLength` | `58` | The length of the needle |
| `weave` | `true` | The cloth shows its threads |
| `bow` | `true` | The thread is tied in a bow at the end |
| `roundDuration` | 5200 ms | Sewing all the way round |
| `unravelDuration` | 1300 ms | The thread coming out of the whole seam |
| `bowDuration` | 900 ms | Tying the bow |

## Good to know

- Pad your content by more than `inset`, so that nothing lies under the seam.
- The needle and the bow reach a little outside the card: leave some room.
- Show the number from `onProgress`, not your own, and it agrees with the seam.
- It sews to the right in a left-to-right app, and to the left in Arabic.
- With "reduce motion" on in the system, the stitches appear at once.
