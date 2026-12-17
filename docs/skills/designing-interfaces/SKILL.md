---
name: designing-interfaces
description: Use when designing or revising a web, mobile or desktop interface, from layout and interaction to visual review in the running app.
---
# Designing interfaces

Use this for visible changes. For Jac components, routes and browser bindings use
`neojac skills pages-and-components`. Skip visual work for a change confined to data or logic.

## Decide what deserves attention

Read the brief, inspect the existing screen and follow its main task once. Identify the person
using it, the first thing they need to see and the next action they should be able to take.
Respect their references, brand, platform conventions and familiar shortcuts.

Choose the composition, density and motion together. For example,

- On a product page, lead with the product in use. Let a strong image set the crop and palette.
  Place the decision and its action together.
- On a dashboard, align comparable values, keep units visible and put filters beside the data
  they change. Let detail open in place so the comparison survives.
- On a phone booking screen, keep the chosen date, price and next action reachable as the list
  scrolls. Make sure the keyboard leaves a way to continue.

## Build the hierarchy

Start with real content, including the longest names. Sketch the narrow layout too. Decide
what stays visible, what wraps and what opens on demand. Group by alignment and space before
adding cards or dividers. Remove any heading, badge or decoration that repeats a nearby cue.

Reuse the project's type, icons and shared styles. Set a small scale for text and spacing.
Give the primary action a clear silhouette. Reserve color for emphasis and state, pairing
status colors with words or symbols. Check contrast in every supported theme. Use relevant
original or licensed assets, keep credits and supply useful alternative text.

Use native controls with accessible names, a logical tab order, visible focus and generous
touch targets. Make every visible action work. Cover empty, loading, error and populated
states. Keep input on failure and offer a way to recover. Animate changes of place or state
only when they help orientation. Respect reduced motion.

## Inspect and refine

Run the app on the App card in neojac code. For a browser page, open its running address
with `neojac browse open <url>`. Capture the same task at several sizes.

```sh
neojac browse set viewport 1440 900
neojac browse screenshot wide.png
neojac browse set viewport 768 1024
neojac browse screenshot tablet.png
neojac browse set viewport 390 844
neojac browse screenshot phone.png
neojac browse errors
```

Look at the images. Does the eye land on the right thing? Check for clipping, overlap,
broken assets, awkward line breaks and unnecessary scrolling. Complete the main task by
keyboard and pointer, then go back. Fix problems in the shared layout or component, capture
again and compare. Report what you exercised and any states you could not inspect.
