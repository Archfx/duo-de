# Surface Pen patches (RAN-1)

This series adds a Surface Pen settings page and menu to duo-de's Android 16
patch stack, using the seven Android 12L screenshots attached to
[RAN-1](https://tracklin.es/tickets/d429b6e3-6cc7-4bcf-a72f-a5cf8a88b91a)
as the feature reference. It is a new implementation, with native Android
controls; it does not include Microsoft's Settings or pen-menu binaries.

## Patches

The existing `patch.sh` includes these files automatically:

- `device_phh_treble/0017`: build the platform-signed `DuoPen` app. Adds an entry
  in Connected devices and the launcher, charger control, writing hand,
  shortcut selection, pen information, and four configurable menu slots.
- `device_phh_treble/0018`: retain the global charger setting in
  `phh-on-data.sh`, including before unlock. Default charging remains enabled.
- `platform_frameworks_base/0013`: consume complete Surface Pen firmware
  gestures in `PhoneWindowManager` and launch the app for the current user.
  Provides a permission-protected bridge to Android's screenshot implementation.

The app's settings entry is disabled on other hardware at boot, and the input
policy only activates when `ro.hardware=surfaceduo2`. It recognises external
Microsoft (USB/Bluetooth vendor ID `045e`) input devices whose name contains
`pen`. Scan codes 190/F20, 189/F19 and 188/F18 mean single click, double click
and hold respectively. The pen's optional Windows modifier is also consumed.
Other keyboard devices and the pen's writing/barrel/eraser events are untouched.

Defaults match the reference: single click opens the menu, double click takes
a screenshot, and hold is off. Slots default to OneNote, Create a page,
Screenshot, and Outlook. Each gesture can be disabled or assigned an action
or installed launcher activity. Menu slots can be changed and reordered by
holding a slot in settings.

## Limits and hardware checks still required

An incremental GApps userdebug test image was built on 5 December 2026 using
this machine's downloaded Android 16 source (`BP4A.251205.006`). Both `DuoPen`
and the full services DEX compiled successfully. The rebuilt APK, services
JAR and charger boot script were assembled over the matching cached ROM's
install list. AVB metadata and an image SHA-256 were generated successfully.
Unit suites and device tests were skipped at the user's request; nothing was
flashed. This was an incremental image build, not a fresh build of every ROM
component.

Stale services optimization and verity sidecars were removed. The device will
regenerate optimization files on first boot, so allow extra boot time. Firmware
updates and digitizer calibration are still outside this implementation.

- Confirm the actual Bluetooth input name, vendor ID, and scan codes with
  `adb shell dumpsys input` and `adb shell getevent -lt` while pressing the
  three gestures. If the vendor layout reports different codes or identity,
  update `DuoPenInput` from the capture rather than broadening the keyboard filter.
- Writing hand positions the menu left or right within the activity's display
  area. It does not alter digitizer calibration, palm rejection, handwriting,
  or cursor rendering.
- Battery uses a foreground Bluetooth GATT reader for the bonded Surface Pen.
  Stock Duo 2 Android 12L's `TouchPenService` reads Battery Service `0x180F`,
  Battery Level `0x2A19`, and enables notifications through descriptor `0x2902`.
  It forwards the result into Android's Bluetooth battery cache; stock Pen Menu
  reads that cache. The initial port only read the cache and omitted its producer.
  The updated reader reads the same characteristic directly, subscribes to updates,
  and refreshes once a minute while settings/menu is visible. It releases its GATT
  client when those screens close. Cached readings expire after five minutes;
  unknown values and connection errors are displayed explicitly. This does not
  publish a value into the system Bluetooth settings cache.
  The original ROM image predates this fix. Install the matching signed update:
  `adb install -r build-validation/pen-battery/DuoPen-battery.apk` (from the workspace
  root). APK compilation and matching signing certificate were verified; hardware
  battery reporting still needs confirmation. No test suites were run.
- Firmware installation/version checks need Microsoft's protocol and are not
  implemented. There is no "up to date" claim.
- Create a page sends `android.intent.action.CREATE_NOTE` to installed OneNote.
  Verify the installed OneNote version handles it. Missing apps or unsupported
  actions show an unavailable message and can be replaced in settings.
- Shortcuts require an interactive, unlocked device. The menu does not wake
  or bypass the lock screen. Screenshots capture the full default display;
  verify the menu has disappeared before the screenshot is captured.
- Charging uses duo-de's existing sysfs node and SELinux grant. Confirm on/off
  with a supported charging cover and repeat after reboot. A failed write
  restores the switch and reports the failure.

## Validation

Requires JDK 17+ and Android SDK platform 36/build-tools 36.0.0:

```sh
JAVA_HOME=/path/to/jdk ANDROID_HOME=/path/to/sdk tools/pen/test.sh
```

The suite extracts the shipped patches, runs action/input-filter tests,
compiles all app Java, links Android resources and the manifest, generates
DEX, applies the charger patch to a fixture, and executes its boot block for
on/off/unset/invalid saved settings. It does not compile `services.jar`.

To also check patch context against an AOSP workspace with the existing duo-de
patches applied, before applying this series:

```sh
tools/pen/test.sh /path/to/aosp
```

Apply the normal duo-de patch stack and build `DuoPen services` followed by the
ROM's normal image target. On a Duo 2, verify:

1. Pair Slim Pen 2; check name and battery state when connected/disconnected.
2. Exercise single/double/hold, including repeats, while writing in an app.
3. Change each gesture to Off, Screenshot, Pen menu, Create a page, and an app.
4. Replace and reorder all four slots; restart the app and check persistence.
5. Check both writing hands, both screens, folded/unfolded and rotated modes.
6. Check screen-off and locked input; shortcuts must not open apps/capture.
7. Toggle charging off/on, reboot each time, and check the hardware behaviour.
8. Connect an ordinary Microsoft keyboard; its F18/F19/F20 and Windows keys
   must retain their original behaviour. Confirm Duo 1/non-Duo behaviour too.
