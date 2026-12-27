# flutils_store

Free Flutter designs. Each design is one folder that works in any Flutter
project: Flutter only, no extra packages, no assets, nothing to set up.

## Use a design

Once on your computer:

```bash
dart pub global activate -s git https://github.com/ao307/flutils_store.git
```

Then, in your project's folder, one line for each design you want:

```bash
dart pub global run flutils_store:add slide_to_confirm
```

It puts the design alone in `lib/slide_to_confirm/`. Import the file named after
the folder; the design's own README shows how to use it.

**Want the page of the video too?** Add `--example`, and it comes beside it as
`lib/slide_to_confirm_example.dart`:

```bash
dart pub global run flutils_store:add slide_to_confirm --example
```

`--to lib/ui` puts it elsewhere, and `--force` replaces the one you have,
your changes in it included.

By hand: copy the folder `lib/<section>/<design>/` into your project's `lib/`,
and `<design>_example.dart` beside it if you want the page. Or, with Node:
`npx degit ao307/flutils_store/lib/<section>/<design> lib/<design>`.

## Sections

| Folder | What is in it |
|---|---|
| `lib/pages` | Full screens |
| `lib/widgets` | Cards and display elements |
| `lib/buttons` | Buttons |
| `lib/inputs` | Text fields, forms and pickers |
| `lib/navigation` | Bottom bars, app bars and tabs |
| `lib/lists` | Lists, grids and ways to scroll |
| `lib/popups` | Dialogs, bottom sheets and alerts |
| `lib/animations` | Transitions and motion effects |

## What every design keeps to

- Imports only `package:flutter/…`, `dart:…`, or files inside its own folder.
- No assets: icons are Flutter's own, drawings are code, images are passed in.
- Text, colors and callbacks are parameters; colors default to your app's theme.
- Used like a library: it wraps your own widgets, and every option, callback and
  controller function is documented in the code.
- Works right-to-left and left-to-right, in light and dark.
- Has an entry file named after the folder, a `README.md` with a sample, and its
  page from the video beside it, `<design>_example.dart`.

`flutter test` checks the first two rules and the last one for every folder.

The `home/` folder belongs to an older app and is not part of these designs.
