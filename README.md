# AlreadyKnown

An addon for World of Warcraft Forever by
[TrueOsiris](https://github.com/TrueOsiris).

Shopping for recipes or patterns? AlreadyKnown shows at a glance which ones
your character has already learned, so you don't buy them twice.

- **Already learned:** the icon gets a soft yellow-orange glow around its edges
  and an orange checkmark.
- **Not learned yet:** the icon looks normal.

![An already-known recipe highlighted at a vendor](img/vendor-recipes.png)

The markings only appear on recipes and patterns in a vendor's shop.
Sometimes the game needs a moment to load item details, so a mark may appear
a second after you open the vendor.

## Settings

Open **Settings > AddOns > AlreadyKnown** to:

- pick your own color for the glow and the checkmark,
- turn the checkmark off if you prefer only the glow,
- reset the colors to the defaults.

Your choices apply to all your characters.

## Installation

The easiest way is to install AlreadyKnown through the
[CurseForge app](https://www.curseforge.com/wow/addons/wow-forever-already-known).

To install it by hand, download the ZIP from
[GitHub Releases](https://github.com/TrueOsiris/wowf-alreadyknown/releases) and
unpack it into your `_forever_\Interface\AddOns` folder. If the game is
running, type `/reload` in chat.

## For developers

Changing the version number in `AlreadyKnown.toc` and pushing it to `main`
publishes a new release automatically. Tests can be run with Lua 5.1:
`lua tests\AlreadyKnown.spec.lua`.