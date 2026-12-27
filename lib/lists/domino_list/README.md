# Domino list

Take something out of the list and the rest topple one after another, like
dominoes, then stand up again in their new places.

<img src="https://raw.githubusercontent.com/ao307/flutils_store/main/media/domino_list.gif" width="300" alt="Domino list">

## Use it

1. In your project's folder, run (the first line is needed only once):

   ```bash
   dart pub global activate -s git https://github.com/ao307/flutils_store.git
   dart pub global run flutils_store:add domino_list
   ```

   Or copy this folder into your project's `lib/` by hand.
2. Import `domino_list.dart`.

The page of the video is [`domino_list_example.dart`](../domino_list_example.dart): add
`--example` to the second line to get it too.

```dart
import 'package:flutter/material.dart';

import 'domino_list/domino_list.dart';

void main() => runApp(const MaterialApp(home: MyPage()));

class MyPage extends StatefulWidget {
  const MyPage({super.key});

  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  List<String> _tasks = const ['Milk', 'Bread', 'Olives', 'Coffee', 'Figs'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: DominoList<String>(
          padding: const EdgeInsets.all(24),
          items: _tasks,
          itemBuilder: (context, task, index) => Material(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(18),
            child: ListTile(
              title: Text(task),
              trailing: IconButton(
                icon: const Icon(Icons.check),
                onPressed: () => setState(
                  () => _tasks = [..._tasks.where((other) => other != task)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

There is nothing to call: give it a new list, and it works out what left. An
item that comes back, as after an undo, stands up in its place.

On a page that scrolls more than this list, put a `SliverDominoList` in your
`CustomScrollView`; it takes the same `items`, `idOf`, `itemBuilder`, `style`
and `onSettled`.

## Options

### DominoList

| Name | Default | What it does |
|---|---|---|
| `items` | required | What to show, in order |
| `idOf` | the item itself | What tells an item from the others, such as its id; needed when you make new objects for the same items |
| `itemBuilder` | required | Builds the tile of an item |
| `style` | `DominoListStyle()` | How they fall and stand up, below |
| `padding` | none | The space around the tiles |
| `controller`, `physics` | none | The scroll |
| `onSettled` | none | Every tile is standing again |

### DominoListStyle

| Name | Default | What it does |
|---|---|---|
| `spacing` | `12` | The space after each tile |
| `reach` | `10` | How many tiles the falling one takes down |
| `angle` | `1.34` | How far over a tile goes, in radians |
| `depth` | `0.0013` | How strong the perspective is; 0 is flat |
| `shade` | black, 45% | What darkens a tile as it turns away |
| `stagger` | 75 ms | From one tile being hit to the next |
| `fallDuration` | 380 ms | One tile falling |
| `restDuration` | 90 ms | All of them lying still |
| `riseDuration` | 520 ms | One tile standing up |

## Good to know

- Always give a **new** list. One that you remove from in place looks the same
  as before, and nothing falls.
- Taking out another while they fall is fine: each goes on from where it is.
- Only what is on the screen is built, so a long list costs nothing more.
- Tiles get a little wider as they fall towards you: leave some room beside
  them.
- With "reduce motion" on in the system, the item is simply gone.
