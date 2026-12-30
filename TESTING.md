# Huber test checklist

## First live check

For a 0.1.0 to 0.1.1 update, use /reload and then /huber. Drag the cheetah or the six dots beside the X. Test the top status strip, the left and right rim, normal tab clicks, typing and close. After another /reload, open /huber and check its position. With a listing open, minimize and drag the mini view without reopening the full phone. Confirm both positions survive a UI scale change. Type /huber reset to clear them.

Two different characters of the same faction on the same server should run the same Huber build. Use a hunter who knows Aspect of the Pack and one volunteer rider. Start in a quiet area, close together. Tell the rider the practice fare is zero.

| Step | Expected result |
| --- | --- |
| Enable Wuber and Huber together. Open both slash commands. | The two phones open independently. Wuber settings stay unchanged. |
| Open /huber escort, choose Travel, Private and a flat 0g fare. Set two nearby stops and click Open for riders. | The hunter sees Boarding and one open seat. |
| Open /huber book on the rider. Wait for discovery, then use Refresh. | The same pickup, destination and free fare appear. Connected alone only confirms a channel join. |
| Request the escort. Accept and invite from the hunter. | Only the named applicant is invited. The private offer disappears from search. |
| Accept the invitation. Move close together, enable Pack and click Ready. | Both characters see Pack and the hunter can depart. |
| Start the escort, close the phone and briefly move apart. | A compact view remains. The hunter gets a warning when Pack is lost or cannot be checked. |
| Regroup. Use /reload during the trip. | The same trip reopens and the timer continues. |
| Mark arrival and confirm, then rate the trip before the hunter closes. | The amount is 0g. One ride appears in each Trips view. The hunter's Gold page adds one escort. |

## Follow-up checks before public release

- Check a second rider, the four-seat limit, an existing party, a declined invite, a cancelled booking and a hunter disconnect. Check that the party stays intact when the phone or service closes.
- Check Pack during ordinary gameplay with the window open and minimized. Observe combat warnings without deliberately putting a passenger in danger.
- Try Flight tour and Example tour. Verify the next stop matches on both clients after each manual confirmation.
- Compare the hourly estimate with elapsed time and confirm that the frozen final fare matches both clients.
- For a separately agreed paid test, verify the trade recipient, cancel once, and confirm the balance remains due. Then check a completed gold-only trade. Use manual settlement only after verifying gold changed hands.
- Test long names, non-English clients, UI scaling and other addons before wider distribution.

If discovery fails, check both versions, both factions and the channel indicator. Check for a free chat-channel slot. With both phones open, allow 30 seconds and refresh once. Capture the first Lua error and the screen where it occurred, without sharing private messages or account details.

## Reproduce the local checks

Run from the project root in PowerShell 7 with Python 3 and lupa providing Lua 5.1. The tests use local mock game APIs. They do not contact WoW.

```powershell
python -m pip install --target .tools lupa
python tests/run.py --render
.\tests\render.ps1 -InputJson .tools/Huber.json -OutputPng preview/Huber.png -Columns 3
python tests/package.py
```

The six suites check currency and history, party and trade events, the message channel, multi-client trips, UI clicks and movement. The movement mock supplies drop coordinates and exercises the actual frame scripts including persistence, scale, clamping and reset. The packager reads the manifest, checks the binding, textures, credits and file list, verifies every ZIP member byte-for-byte and loads the extracted addon with a minimal mock. Visuals are local renders from the frame tree. Actual WoW rendering and delivery require the live check above.
