# AlreadyKnown

World of Warcraft Forever addon (Interface 16001).

At a merchant, recipes your current character already knows get a translucent
light-orange overlay around their icon edges, fading to a clear center. Unknown
recipes and other items are not highlighted. The overlay is only shown on the
Merchant tab, not Buyback.

![Known recipes highlighted at a vendor](img/vendor-recipes.png)

The screenshot shows a customized green overlay; the default is light orange.

The addon uses the game's localized "Already Known" tooltip line. If item data
is still loading, the highlight appears after the client receives it.

Open Settings > AddOns > AlreadyKnown to choose the overlay color or reset it
to the default light orange. The color is saved across characters and changes
apply immediately. Canceling the color picker restores the previous color.
Existing saved colors are preserved; use Reset to default to switch to orange.

Install the files in `_forever_\Interface\AddOns\AlreadyKnown`. Enable the addon
on the character selection screen if necessary, then use `/reload` if the game
was already running. Open a recipe vendor to check the result.

The included `tests\AlreadyKnown.spec.lua` is not loaded by the game. With
Lua 5.1 installed, run it from this directory with:

```text
lua tests\AlreadyKnown.spec.lua
```
