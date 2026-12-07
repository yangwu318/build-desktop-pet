---
name: build-desktop-pet
description: Create or extend a standalone Mac desktop pet from a named character or original reference art. Use for 桌宠 creation, character research, animated outfits and fitting rooms, idle rotation, scheduled scenes, pointer and click interactions, or extending an existing desktop pet. For an asset used exclusively by the native ChatGPT or Codex Pets panel, use that product's pet workflow.
license: MIT
---

# Build a desktop pet

Deliver an editable character project and a tested app. Reuse the user's existing project and accepted artwork when continuing an upgrade. For a new Mac desktop pet, copy [the Swift/AppKit starter](assets/mac-starter) into the target project and build it once before replacing the sample character. Other desktop platforms can reuse the research and animation workflow with an appropriate runtime.

## Ground the character

- **Existing character or IP**: identify the creator, franchise, or version. Search broadly across the web and the relevant platforms. Use a platform search tool when available. Cross-check creator posts, official model sheets, and public footage. Record a URL and, for motion, a timestamp where available. Write down repeated traits, signature outfits, and recurring motions separately from temporary costumes and poses. Mark uncertain findings. A still can establish a pose, while motion needs a sequence or reliable description.
- **Original character**: inspect the user's references directly and preserve their originals. Describe the silhouette, proportions, palette, materials, distinctive marks, garments, and visible angles. Label unseen angles or movements as proposed design choices. Keep private references local unless the user authorized sharing them.
- Save a compact character brief with confirmed features, variation rules, source pointers, and a canonical pose. If a recognizable IP cannot be reproduced under the applicable rules, propose a distinct original design using broad style cues. Track creator-provided, generated, and third-party files separately so that a later public release can include only material cleared for redistribution.

## Build the art and behavior

- Use the canonical pose as a reference for animation and outfit generation. Keep approved sources, derivation notes, and alpha-ready frames. Register feet, glasses and similar landmarks on the same canvas. Check identity and outfit motion at actual desktop size. See [scenes and asset QA](references/scenes.md) for clothing, props and layered sequences.
- For direct interaction, give the pet its own window hit region. Disambiguate single click from double click, cancel a pending single-click action on drag, and keep transparent regions pass-through. Give the user a discoverable right-click menu for outfits and gestures.
- Keep separate clocks for animation and real-world schedules. Resolve user gestures and explicit outfits first, then any verified work/context events, scheduled scenes, the idle rotation, and base idle. Resume a scheduled scene based on its current slot when interrupted. Hold the original desktop anchor while staging a fitting room or prop. When using new Mac projects, see [the editable manifest and build contract](references/starter.md).
- Make the intended change at the smallest useful scope. Cooling down an idle nap, choosing a prop side, resuming a timed scene, and committing an outfit inside a curtain belong to behavior rules, so test those without waiting or relying on individual pixels.

## Deliver and extend

Preserve source art, the character brief, app source, the editable action/outfit manifest, build commands, and tests. Use stable IDs across releases, keep prior verified builds, and check saved outfits and position after relaunch. Future requests can come through the chat and update the same project. Add an in-app submission or account integration only when the user requests it.

Before sharing, verify the real packaged app plus the source build. Check actual-size fronts and sides, affected outfits, seams and alpha, input routing, screen edges, and the relevant schedule boundaries with an injected clock. A new standalone app uses its own bundle ID. A native Pets integration or public upload is a separate deliverable when requested.
