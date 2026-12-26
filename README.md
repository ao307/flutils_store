# flutils_store

Free Flutter designs. Each design is one folder that works in any Flutter
project: Flutter only, no extra packages, no assets, nothing to set up.

## Use a design

1. Open its folder: `lib/<section>/<design>/`.
2. Copy the whole folder anywhere inside your project's `lib/`.
3. Import its entry file, the one named after the folder. The design's own
   README shows how to use it.

To copy one folder without cloning the repository:

```bash
npx degit ao307/flutils_store/lib/<section>/<design> lib/<design>
```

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
- Has an entry file named after the folder, and a `README.md` with a sample.

`flutter test` checks the first two rules and the last one for every folder.

The `home/` folder belongs to an older app and is not part of these designs.
