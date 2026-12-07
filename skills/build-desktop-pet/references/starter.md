# Mac starter contract

The starter is a grid-free Swift/AppKit example. Mote is an original illustration drawn in Swift. The renderer also accepts registered PNG frames. Its animator and model can be tested independently of the floating window.

| File or field | How to extend it |
| --- | --- |
| `Resources/pet.json` | Version 1 holds the name, default outfit, playback multiplier, idle cadence and ordered rotation, outfits, actions, and local-time slots. |
| `outfits[]` | Set a stable lowercase ID, a display label, a six-digit RGB color, and a demo garment of `none`, `scarf` or `coat`. The demo garment is also the fallback when no custom frames exist. |
| `actions[]` | An ID, label, motion preset, and positive nominal duration in animation seconds. Leave `idle`, `wave`, `jump` and `run` present for default bindings. |
| `actions[].frames` | Optional dictionary of outfit ID to an ordered array of equally timed 160×168 transparent PNGs. Paths are relative to Resources, e.g. `frames/moss/cheer-01.png`. Existing frame lists may be shared where the visual result is intended. |
| `schedule[]` | Local `HH:mm` start and exclusive end and an action ID. An end earlier than the start spans midnight. Earlier entries win when slots overlap. |
| `Sources/Model.swift` | Manifest validation, scheduling, click timing and fitting layout. Inject a Date and monotonic time to test transitions. |
| `Sources/Artwork.swift` | Demo artwork, motion presets and frame loading. Presets are `idle`, `wave`, `jump`, `run`, `blink`, `stretch`, `sip` and `sleep`. |
| `Sources/PetView.swift` | AppKit rendering, right-click menu, drag, pass-through, fitting, and save/restore. |

Make edits in a copied project. Build with `./build.sh` and run `./test.sh`. On an active Mac desktop, `./test.sh --window` validates the view. The starter builds for its host architecture using the installed Apple developer tools. It defaults to macOS 13 or newer. The ZIP ships source and a preview. It builds a local, ad-hoc signed application on the user's Mac.

Choose a unique bundle ID for a separate new pet by passing `PET_BUNDLE_ID=org.example.my-pet ./build.sh`; reuse the same ID for updates to keep preferences. Update Info.plist and the output name when turning the starter into a standalone release. Prefer a separate versioned release directory for upgrades. The demo rebuild uses the same filename in its local build directory.

You can add a basic action or a demo garment using only the manifest. For a fully custom pet, cover every reachable action/outfit pair, including idle and run inside the fitting room, or replace the demo renderer. Missing pairs use the illustrated Mote fallback. Keep frame validation in the build/test workflow. Extend the model and view together if an action needs timed layers, a scene that takes multiple minutes, or its own interaction rules.
