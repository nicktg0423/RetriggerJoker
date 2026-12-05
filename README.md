# RetriggerJoker

Adds the **Retrigger Deck** to Balatro. Every time a Joker's effect fires, it has a chance to fire again, and that retrigger can fire again too, up to 10 times in a row.

## What it does

- **Every Joker effect counts,** not just scoring: a scaling Joker grows again, a Joker that creates cards creates another, end-of-round effects repeat. Blueprint and Brainstorm roll for their own copies.
- **Chance:** 1 in 3 by default. 1 in 2 and 1 in 4 are in the config.
- **Chains:** each retrigger rolls again at the same odds, up to 10 extra triggers.
- **Oops! All 6s** (off by default): when on, each Oops! All 6s doubles the odds, so 1 in 3 becomes 2 in 3, and 1 in 2 with one Oops always chains all 10 times.
- Only Jokers retrigger. Playing cards, consumables and vouchers work as normal.
- Retriggers use the run's seed, so the same seed plays out the same way.

**End-of-round cash** (off by default): Golden Joker, Cloud 9, Rocket, Satellite and Delayed Gratification pay outside the normal Joker effects, so they don't retrigger unless you turn this on. When on, their payout rolls the same chain and is multiplied (Golden Joker x3 pays $12), and the cash-out row shows the multiplier.

## Installation

1. Install [Steamodded](https://github.com/Steamodded/smods) 1.0.0~BETA-1620a or newer, and [Lovely](https://github.com/ethangreen-dev/lovely-injector).
2. Download the latest release, unzip it, and put the folder in your `Mods` folder:

```
Mods/
  RetriggerJoker/
    RetriggerJoker.lua
    RetriggerJoker.json
    config.lua
    localization/
      en-us.lua
```

3. Pick the Retrigger Deck when starting a new run.

### Config

- **Retrigger chance** (1 in 2, 1 in 3 or 1 in 4; default 1 in 3).
- **Oops! All 6s improves the odds** (off by default).
- **End-of-round cash Jokers retrigger** (off by default).
- **Odds on screen during the run** (on by default): a small "Again!" box above the deck.
- **Odds on every Joker's tooltip** (on by default).
- **Odds in JokerDisplay** (off by default): adds the odds under each Joker. This option only appears if JokerDisplay is installed; the mod works the same without it.

Chance, Oops and end-of-round cash are read when a run starts, so changes apply to your next new run. The display options apply right away.

## Credits

The deck art is a recolour of the game's Anaglyph Deck back.

## License

MIT
