# Side by side apps (two panel window policy)

Brings back the stock 12L behaviour in tablet mode: an app can run on one screen
(either) or span both, and a launcher on the free screen opens apps there.

## Enabling

On by default. Turn it off or on in Settings > DUO-DE Treble Settings > DUO-DE
features > "Open apps on one screen", then reboot (it is read once at boot). The
switch sets `persist.sys.phh.duo.panels`.

Check with `adb shell dumpsys window containers | grep -E 'Panel0|Panel1'`.

To pick apps that always open over both screens, use "Always open on both screens"
on the same page. It applies from the next launch of the app. The list is in
`adb shell settings get global duo_spanned_apps`, as comma separated packages.

## Using it

- An app opens on the screen whose launcher icon was tapped, and stays on that screen.
- Drag the handle at the top of an app to the middle to span both screens, or to a
  screen to move it there.
- Pull an app up from the bottom bar, carry it sideways and rest: a haptic click
  arms the drop. Drop on the hinge to span both screens, on the other screen to
  move it there. Needs gesture navigation.
- Home (swipe up) goes home on the screen it was done on; from a spanned app it
  goes home on both screens.
- The keyboard shows on, and only resizes apps on, the screen being typed into.

## Patches

- `platform_frameworks_base/0006-0008`: consumer fan out, `DuoPanelGeometry`, and
  the policy itself (`DuoDisplayAreaPolicyProvider`, one DisplayArea group per screen).
- `platform_frameworks_base/0030`, `platform_packages_apps_Launcher3/0018`: on by
  default, and the top handle.
- `platform_frameworks_base/0014-0029`: moving and spanning running apps, launch
  on the tapped screen, keyboard placement, recents and Home per screen (also with
  another home app, such as Microsoft Launcher).
- `platform_packages_apps_Launcher3/0005-0017`: hinge-aware Launcher3, gestures on
  the screen they start on, and the drag to span or move an app.
- `device_phh_treble/0019`: the pen menu stays on one screen.

## Checking

`tools/hinge_lint.py` lists UI elements over the hinge on a connected device.
Logs: `adb logcat -s DuoDisplayAreaPolicy DuoDrag Transition`.

## Known gaps

- A recents gesture started on the screen that does not hold focus may minimize
  the app on the focused screen instead.
