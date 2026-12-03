# AlreadyKnown

World of Warcraft Forever addon (Interface 16001).

At a merchant, recipes your current character already knows get a translucent
light-green overlay around their icon edges, fading to a clear center, and a
red-orange checkmark near the bottom-right. Unknown recipes and other items
are not highlighted. These indicators appear only on the Merchant tab, not
Buyback.

![Known recipes highlighted at a vendor](img/vendor-recipes.png)

The screenshot shows the overlay before its opacity was increased and the
checkmark was added.

The addon uses the game's localized "Already Known" tooltip line. If item data
is still loading, the highlight appears after the client receives it.

Open Settings > AddOns > AlreadyKnown to choose the overlay and checkmark
colors independently or reset them to light green and red-orange. Click a color
swatch or its Choose color button to open the color picker. The settings are
saved across characters and changes apply immediately. Canceling the color
picker restores the previous color.
Existing custom colors are preserved. The previous orange default is changed
to green once when upgrading. The checkmark is enabled by default and can be
turned off separately in the same settings.

Install the files in `_forever_\Interface\AddOns\AlreadyKnown`. Enable the addon
on the character selection screen if necessary, then use `/reload` if the game
was already running. Open a recipe vendor to check the result.

The included `tests\AlreadyKnown.spec.lua` is not loaded by the game. With
Lua 5.1 installed, run it from this directory with:

```text
lua tests\AlreadyKnown.spec.lua
```
