# Independent language packs

The current Flutter app and its illustrated Help, welcome tour, catalogue labels and descriptions use one offline translation folder: `assets/languages/`. The native calibration camera reads the same packaged files. English is the fallback for missing translations; the original Bokmål choice is migrated automatically. No account or network connection is needed for language selection.

## Add a language

1. Copy `assets/languages/en.json` to a file such as `assets/languages/pt-BR.json`.
2. Change the `code` field to match the filename, and set `name` to the language's native display name. Set `rtl` to `true` only for right-to-left languages.
3. Translate the values in `strings`, not the English keys. Preserve placeholders such as `{count}`, `{table}` and `{panel}`, product names and stable technical identifiers. Keep the wording of app controls consistent with the illustrated Help.
4. Run the Flutter tests and repository audit, then build the APK. The app discovers every valid JSON file in this bundled folder automatically; there is no language registration list or Dart code change needed.

An incomplete pack is permitted and missing values fall back to English. Invalid or mismatched packs are ignored; the repository audit rejects malformed schemas, duplicates, blank values and changed placeholders. The language picker displays the native name and marks the selected language; the app remembers it independently of the phone's system language.

When adding a visible string, use `tr('English source text')` or `trFormat('Text with {placeholder}', {...})`; add the exact English key to the English file and compatible translations to the other packs. For illustrated Help, use `_HelpText('English source text')` and the same language files rather than inline bilingual text.

For a new locale, Flutter's bundled Material localizations provide system-widget strings when that locale is supported; otherwise Material widgets fall back to English while app strings and text direction still use the selected pack. The optional legacy Classic Studio retains its original native UI.
