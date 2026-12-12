# AppFilter — Specs

## Summary

The switcher shows an app filter bar directly below the search field. Each app has a clickable
button with its name and icon when available. Text search is a separate filter: a window is drawn
only when it passes both.

## Behavior & edge cases

- **No selection** shows every app. A selected pid shows only windows of that pid.
- **One button per pid.** Later windows of the same pid do not add another button. Cursor, iTerm2,
  Google Chrome, ChatGPT, and Sublime Text stay in that order ahead of every other app. The rest
  sort case-insensitively, and a preferred name matches case-insensitively and exactly (so
  "Google Chrome Canary" stays in alphabetical order). A blank name uses the caller's unnamed
  label. A repeated title gets a `" (2)"` suffix to tell the buttons apart.
- **All apps** stays at the start even when no apps are available. It clears the app selection
  without clearing the text query. A selection whose app has left returns to All apps.
- **Overflow** scrolls horizontally within the bar. A new switcher session starts at the beginning.
- Clicking an app does not enter search editing or take the caret from the search field.

## Test scenarios

Mirrors `AppFilterTests.swift` 1:1.

### A. Matching a window
- **testNilSelectionShowsEveryApp** — a nil pid matches every window.
- **testSelectedPidShowsOnlyThatApp** — the selected pid matches itself and rejects another.

### B. Building the bar
- **testChoicesDedupeSortAndSuffixRepeatedNames** — one option per pid, case-insensitive sort, blank name replaced, repeated title suffixed.
- **testPreferredAppsSortAheadOfTheAlphabeticalRest** — Cursor, iTerm2, Google Chrome, ChatGPT, and Sublime Text lead, in that order; a missing preferred app leaves no gap; "cursor" still pins; "Google Chrome Canary" stays alphabetical.
- **testResolvedSelectionDropsAnAppThatLeft** — a pid still in the list is kept; a missing pid and nil become no selection.
- **testFilterBarListsAllAppsFirstInChoiceOrder** — All apps is first, followed by the sorted apps.
- **testFilterBarKeepsAllAppsWhenThereAreNoChoices** — All apps remains available by itself.
