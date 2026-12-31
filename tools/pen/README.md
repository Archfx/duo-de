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
  shortcut selection, pen information, and four configurable menu slots. Explicit
  Settings tile icon/tint metadata supplies the pen icon in Connected devices;
  Android 16's tile loader does not fall back to the application launcher icon.
- `device_phh_treble/0018`: retain the global charger setting in
  `phh-on-data.sh`, including before unlock. Default charging remains enabled.
  The sysfs node is inverted (`0` charges, `1` stops). With "only when plugged
  in" set, boot starts with charging off and the persistent `DuoPen` process
  switches it on power connect/disconnect.
- `platform_frameworks_base/0013`: consume complete Surface Pen firmware
  gestures in `PhoneWindowManager` and launch the app for the current user.
  Provides a permission-protected bridge to Android's screenshot implementation.

The app's settings entry is disabled on other hardware at boot, and the input
policy only activates when `ro.hardware=surfaceduo2`. It recognises external
Microsoft (USB/Bluetooth vendor ID `045e`) input devices whose name contains
`pen`. Scan codes 190/F20, 189/F19 and 188/F18 mean single click, double click
and hold respectively. The pen's optional Windows modifier is also consumed.
Other keyboard devices and the pen's writing/barrel/eraser events are untouched.

Single click opens the menu, double click takes a screenshot, and hold is off.
Slots default to Off, Off, Screenshot, and Outlook. The OneNote and Create a page
presets have been removed at the user's request; existing saved `onenote`/`note`
assignments migrate to Off. OneNote can still be selected through the installed-app
picker, including any enabled shortcuts it publishes. Each gesture can be disabled or assigned an action
or installed launcher activity. Selecting an app opens a submenu with Open app
and its enabled Android manifest/dynamic/pinned shortcuts for the current user.
When Open app is the only option it is selected immediately, without a submenu.
This uses `LauncherApps` with platform-signature `ACCESS_SHORTCUTS` permission;
it does not enumerate arbitrary internal app activities. Menu slots can be
changed and reordered by holding a slot in settings.

## Interface

The native UI follows the original 12L references: a large Surface Pen title,
spacious preference rows with separate labels and summaries, and full-page
shortcut pickers with Actions/Apps sections, radio indicators and actual app
icons. The gesture picker has an On/Off switch; turning it on restores the last
chosen action. The menu editor shows four equal icon tiles with an outline on
the selected slot, plus touch-and-hold reordering. App subactions and writing
hand use rounded dialogs. Single-option app choices still skip the submenu.

The floating menu has a rounded panel, separate pen-name and battery labels,
a settings gear and four icon tiles, with no raised button chrome. Colors
follow the system light/dark setting, using the screenshots' charcoal/cyan
palette in dark mode. Screen insets, scaled text, descriptive accessibility
labels and 48dp control targets are retained. Removed presets remain removed;
no firmware-status claim is added. Successful hand-HAL requests no longer
show technical implementation text in the normal settings flow.

The UI was compiled, but has not been visually verified on the device. The
settings activity's foreground battery lifecycle now covers its internal pages
so opening a picker does not leak or double-register its Bluetooth reader.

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
- Writing hand now uses the stock hardware path: secure `eos_pen_dexterity`
  (`0` left, `1` right) and `vendor.surface.touchpen@1.0::ITouchPen.setDexterity`.
  The minimal HIDL adapter matches the stock proxy's one-way transaction 2.
  The stock vendor policy permits `system_app` to access this HAL. The request
  runs off the UI thread, is restored at boot/settings entry, and is retried on
  HAL death while the process lives. The UI reports failure instead of saving
  an unapplied selection. The HAL does not return an acknowledgement of physical
  palm rejection; compare both hands on hardware. This also positions the menu.
  Settings now uses its own title with system-bar/cutout/keyboard insets to keep
  the first controls clear of the Android 16 top banner.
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
  The original ROM image predates the APK fixes. The latest update is
  `build-validation/pen-battery/DuoPen-styled-menu.apk` (from the workspace root),
  installed with `adb install -r`. It includes the battery fix. APK compilation
  and matching signing certificate were verified; battery reporting, app shortcuts
  and palm-rejection behaviour still need hardware confirmation. No test suites
  were run, as requested.
- Firmware installation/version checks need Microsoft's protocol and are not
  implemented. There is no "up to date" claim.
- App actions come from installed launcher activities and app-published shortcuts.
  No OneNote-specific create-note intent or synthetic submenu item is supplied.
  Missing apps or removed/disabled shortcuts report unavailable. Published actions
  depend on the installed app version and can require signing in/opening the app.
- The quick menu uses an isolated `singleInstance` task. Its settings button
  opens the normal settings task with NEW_TASK/CLEAR_TOP/SINGLE_TOP, preventing
  a later pen press from bringing the entire settings task forward. Repeated
  pen presses are handled through `onNewIntent`, including changes of gesture.
- Shortcuts require an interactive, unlocked device. The menu does not wake
  or bypass the lock screen. Screenshots capture the full default display;
  verify the menu has disappeared before the screenshot is captured.
- Charging uses duo-de's existing sysfs node and SELinux grant. Confirm on/off
  with a supported charging cover and repeat after reboot. A failed write
  restores the switch and reports the failure.

## Validation

Requires JDK 17+, Android SDK platform 36/build-tools 36.0.0, and a compiled
Android platform framework JAR exposing hidden `HwBinder`/`HwParcel` APIs:

```sh
JAVA_HOME=/path/to/jdk ANDROID_HOME=/path/to/sdk \
  PEN_PLATFORM_JAR=/path/to/framework-minus-apex.jar tools/pen/test.sh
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
3. Change each gesture to Off, Screenshot, Pen menu, an installed app, and a published app shortcut.
4. Replace and reorder all four slots; restart the app and check persistence.
5. Check both writing hands, both screens, folded/unfolded and rotated modes.
6. Check screen-off and locked input; shortcuts must not open apps/capture.
7. Toggle charging off/on, reboot each time, and check the hardware behaviour.
   Repeat with "only when plugged in": plug/unplug the Duo and check the pen.
8. Connect an ordinary Microsoft keyboard; its F18/F19/F20 and Windows keys
   must retain their original behaviour. Confirm Duo 1/non-Duo behaviour too.
