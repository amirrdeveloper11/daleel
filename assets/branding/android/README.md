# DALEEL Android launcher icons

The project archive has no `android/` platform folder, so these resources are staged here (and are not bundled into the app; `pubspec.yaml` only lists top-level `assets/branding/`).

After creating or restoring the platform folder (`flutter create --platforms=android .`), install them with:

```bash
cp -r assets/branding/android/res/* android/app/src/main/res/
```

Then make sure `android/app/src/main/AndroidManifest.xml` has, on `<application>`:

```xml
android:icon="@mipmap/ic_launcher"
android:roundIcon="@mipmap/ic_launcher_round"
```

Contents
- `mipmap-{mdpi..xxxhdpi}/ic_launcher.png`, `ic_launcher_round.png` — legacy icons (pre-Android 8).
- `mipmap-*/ic_launcher_foreground.png`, `ic_launcher_background.png`, `ic_launcher_monochrome.png` — adaptive layers (108dp canvas; glyph scaled into the 66dp safe circle).
- `mipmap-anydpi-v26/ic_launcher.xml`, `ic_launcher_round.xml` — adaptive definitions incl. Android 13 themed (monochrome) icon.
- `play_store_icon_512.png` — Play Console store icon.

Source art: `../app_icon.svg`, `../app_icon_foreground.svg`. Remove the default Flutter `ic_launcher.png` files if `flutter create` generated them (the copy above overwrites them). Not tested on a device or launcher.
