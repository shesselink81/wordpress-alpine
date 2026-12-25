# Themes

`sabossi/` is the WordPress block theme for sabossi.nl. Build an installable zip:

```bash
cd themes && zip -r sabossi.zip sabossi
```

Upload it in wp-admin under Weergave > Thema's > Thema toevoegen.

- **Optredens:** wp-admin > Agenda. Past gigs disappear from the site by themselves.
- **Text and sections:** Weergave > Editor. The patterns "Tekst met foto" and "Muziek, met mix" are in the Sabossi category.
- Fonts (Anybody, Instrument Sans) are self-hosted under the SIL Open Font License.
- **Photos and videos:** the "Beeld" section reads them from `sabossi/assets/media/`. They are kept out of this public repository. Copy that folder back in from the latest zip or the live site before you build a new zip, because installing a zip without it removes the media from the site. Without the folder the section is hidden.
