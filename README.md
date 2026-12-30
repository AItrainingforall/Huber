# Huber · Run with the Pack

**[Download Huber 0.1.1 for WoW Forever](https://github.com/AItrainingforall/Huber/releases/download/v0.1.1/Huber-0.1.1.zip)** · [Beta notes](https://github.com/AItrainingforall/Huber/releases/tag/v0.1.1) · [Report a problem](https://github.com/AItrainingforall/Huber/issues/new)

Huber helps hunters offer on-foot escorts with **Aspect of the Pack**. Riders can browse routes, see fares and request a spot. Hunters can lead one rider or a group of up to four, check who has Pack and see combat warnings. Everyone controls their own character.

![A simulated free run from Goldshire to Stormwind showing the hunter's offer, the rider's search results and the party's Pack status](preview/Huber-Free-Run.png)

*Sample trip using the addon's interface with fictional players. This beta targets WoW Forever 1.60.1, interface 16001, in English.*

## Install on both clients

1. Close WoW. Download **Huber-0.1.1.zip** using the link above. The GitHub source archives are for developers.
2. Extract the `Huber` folder into `World of Warcraft\_forever_\Interface\AddOns\`. Check that the file is at `AddOns\Huber\Huber.toc`.
3. Start the game, enable **Huber** and type `/huber` or click the cheetah by the minimap. Both players need Huber. Wuber is optional and uses separate settings.

## Try a free escort

Pick two nearby stops. Use characters on the same realm and faction, with a hunter who knows Aspect of the Pack.

| Hunter | Rider |
| --- | --- |
| Open `/huber escort`. Choose **Travel**, **Private**, pickup and destination. Set **Flat** to **0g** and click **Open for riders**. | Open `/huber book`. Find the hunter, choose **View**, check that the fare is **Free**, then click **Request escort**. |
| Click **Accept**, then **Invite**. | Join the party, meet the hunter and click **Ready**. |
| Activate Pack yourself and click **Start escort**. Drop Pack before taking damage to avoid dazes. | Stay close enough for the buff. Tell the hunter if you lose it. |
| Click **Mark arrival**, then **Confirm**. Wait for the rider's rating before clicking **Finish escort**. | Rate the trip and click **Done**. Look for the completed ride in **Trips**. |

**Known issue in 0.1.1** · The booking review can show a generic trade reminder even when the fare is **Free**. No trade is needed on a 0g trip.

If the list is empty, check that both players have the same version, the hunter has opened a route and both have a free chat channel slot. Allow 30 seconds and click **Refresh**.

## More ways to use Huber

- **Travel** for point-to-point routes, **Protection** for guarded trips, or **Flight tour** for up to five stops. Riders speak to the flight masters themselves.
- **Flat**, **Route** and **Hourly** fares are per rider. Hunters can edit suggestions or enter 0g. For paid rides, verify and complete the trade in-game. Huber records payments and cannot enforce them.
- Drag the header or six dots to move the phone. The compact view has its own saved position. Use `/huber reset` to recenter both, `/huber trips` for history and `/huber gold` for earnings.
- Offers share the route, price and seats with other Huber users. The addon stores player names, trips, favorites and fares per character. Keep private chat and account details out of public bug reports.

## Test and contribute

[First run guide](Huber/First%20Run.txt) · [Live checklist and offline test commands](TESTING.md) · [Report a bug](https://github.com/AItrainingforall/Huber/issues/new)

Please include your addon version, hunter or rider role, what you clicked, what you expected and what happened. If you have a screenshot or Lua error, remove private details before attaching it.

## Credits and license

Huber is an independent fork of portions of [Wuber 3.0.1](https://www.curseforge.com/wow/addons/wuber) by [AnitaLift](https://www.curseforge.com/members/anitalift/projects), adapted for hunter escorts. See the [modification and artwork credits](Huber/NOTICE.txt), [GNU GPL v3](LICENSE) and [Inter font license](Huber/Media/fonts/OFL.txt). The cheetah icon was created with AI assistance.
