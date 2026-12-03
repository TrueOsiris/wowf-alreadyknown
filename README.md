# AlreadyKnown

World of Warcraft Forever addon (Interface 16001) by
[TrueOsiris](https://github.com/TrueOsiris).

At a merchant, AlreadyKnown marks patterns and recipes your current character
already knows:

- **Already known:** the icon has a translucent yellow-orange edge and an
  optional orange checkmark.
- **Not marked as known:** the icon has no AlreadyKnown overlay or checkmark.

These indicators appear only on the Merchant tab, not Buyback. Other item types
are not highlighted.

![An already-known recipe highlighted at a vendor](img/vendor-recipes.png)

The addon uses the game's localized "Already Known" tooltip line. If item data
is still loading, a known item may temporarily appear unmarked until the client
receives it.

Open Settings > AddOns > AlreadyKnown to choose the overlay and checkmark
colors independently or reset them to yellow-orange and bright orange. Click a color
swatch or its Choose color button to open the color picker. The settings are
saved across characters and changes apply immediately. Canceling the color
picker restores the previous color.
Existing custom colors are preserved. Saved colors matching previous defaults
are changed to the new defaults once when upgrading. The checkmark is enabled
by default and can be turned off separately in the same settings.

Install the files in `_forever_\Interface\AddOns\AlreadyKnown`. Enable the addon
on the character selection screen if necessary, then use `/reload` if the game
was already running. Open a recipe vendor to check the result.

The version is defined in `AlreadyKnown.toc` as `major.minor.patch`. When a
version change is pushed to `main`, GitHub Actions creates a release and an
addon ZIP containing only the files needed in-game. Use a new version for each
release; existing version tags cannot be reused for a different commit.

The included `tests\AlreadyKnown.spec.lua` is not loaded by the game. With
Lua 5.1 installed, run it from this directory with:

```text
lua tests\AlreadyKnown.spec.lua
```
