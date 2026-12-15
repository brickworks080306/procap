# 0011: Poppins for all app text

Date: 2026-12-11. Status: accepted.

## Decision

The app's text is Poppins (regular, medium, semi-bold and bold, in `app/assets/fonts/`, SIL OFL), set once in
`app/lib/core/theme/app_theme.dart`. It replaces Inter for text and IBM Plex Mono for small captions and figures
(`procapMono` now names Poppins, so the screens using it need no change). The games keep their own fonts.

## Why

- Utkarsh found Inter with mono captions plain and cheap-looking; Poppins is rounder and more confident, and is
  common in polished Indian apps.
- Poppins has Devanagari letters, so Hindi and English look like one design. Inter has none, so Hindi fell back to
  the phone's font.

## Cost

About 630 KB more download (four static weights); Inter stays for the games. Poppins is a little wider than Inter:
the whole widget test suite was run with Poppins loaded and no text overflowed on a 360-wide phone.
