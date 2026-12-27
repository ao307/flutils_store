# Sun clock

A time picker that is a sky: drag the sun, and every card on the page throws its
shadow the other way. When the sun sets, the moon comes up.

<img src="https://raw.githubusercontent.com/ao307/flutils_store/main/media/sun_clock.gif" width="300" alt="Sun clock">

## Use it

1. In your project's folder, run (the first line is needed only once):

   ```bash
   dart pub global activate -s git https://github.com/ao307/flutils_store.git
   dart pub global run flutils_store:add sun_clock
   ```

   Or copy this folder into your project's `lib/` by hand.
2. Import `sun_clock.dart`.

The page of the video is [`sun_clock_example.dart`](../sun_clock_example.dart): add
`--example` to the second line to get it too.

```dart
import 'package:flutter/material.dart';

import 'sun_clock/sun_clock.dart';

void main() => runApp(const MaterialApp(home: MyPage()));

class MyPage extends StatefulWidget {
  const MyPage({super.key});

  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 30);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SunClock(
          time: _time,
          onChanged: (time) => setState(() => _time = time),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SunClockDial(),
              const SizedBox(height: 48),
              SunClockShadow(
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      _time.format(context),
                      style: const TextStyle(color: Colors.black),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

There are three parts: `SunClock` around the page keeps the time,
`SunClockDial` is the sky, and `SunClockShadow` goes around each thing that
should throw a shadow. The sky and the shadows can be anywhere inside.

For anything else that should change with the light, ask for it:

```dart
final light = SunClock.lightOf(context);

light.isNight;  // the moon is up
light.height;   // 0 at the horizon, 1 at the top
light.wash;     // a colour to lay thinly over a page
```

## Options

### SunClock

| Name | Default | What it does |
|---|---|---|
| `time` | required | The time it shows; change it and the sun travels there |
| `onChanged` | required | Each new time as the sun is dragged; null turns it off |
| `child` | required | The page that stands in this light |
| `minuteStep` | `5` | The times that can be picked, in minutes |
| `moveDuration`, `moveCurve` | 700 ms, `easeInOutCubic` | The way to a `time` you give |

### SunClockDial

| Name | Default | What it does |
|---|---|---|
| `aspectRatio` | `1.7` | Its width for each unit of height |
| `radius` | `32` | The corners |
| `bodySize` | `54` | The width of the sun and the moon |
| `sunColor`, `moonColor` | yellow, white | Their colours |
| `semanticLabel` | none | What a screen reader calls it |
| `child` | none | Something over the sky, such as the time |

### SunClockShadow

| Name | Default | What it does |
|---|---|---|
| `child` | required | What throws the shadow; it has to be solid |
| `height` | `12` | How high it stands: twice the height, twice the shadow |
| `radius` | `20` | The corners of `child` |
| `color` | blue-black | The darkest the shadow gets |
| `longest` | `5` | The longest shadow, in times the height |

## Good to know

- The sun is up from 6:00 to 18:00, in every season.
- A finger on the sky moves the sun and does not scroll the page: leave some of
  the page beside it.
- The shadow is drawn outside its card. Something that clips, or a card drawn
  before its neighbour, can cover part of it or be covered by it.
- In Arabic the sun rises on the right, where the page starts.
- The arrow keys move it by one step, and so does a screen reader.
- With "reduce motion" on in the system, the sun jumps to a time you give it.
