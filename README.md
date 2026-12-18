# HackerNews

An unofficial Hacker News reader for the **PocketBook InkPad Color 3** (PB743K3, Qt 6.8.2 firmware). Browse eight stories per page, read linked articles in adjustable type, and follow nested discussions without scrolling. No account required.

| Front page | Article | Discussion |
|:---:|:---:|:---:|
| ![Eight ranked stories with separate comment buttons](screenshots/front-page.png) | ![A paginated article with a heading and code sample](screenshots/article.png) | ![Nested replies with Fold and Parent controls](screenshots/discussion.png) |

Desktop Qt screenshots using fictional stories. More views: [Ask HN](screenshots/ask.png) · [Folded replies](screenshots/folded.png) · [Saved stories](screenshots/saved.png).

## Compatibility

Only the **InkPad Color 3** has been tested on physical hardware. The other ratings are estimates. HackerNews needs PocketBook’s Linux firmware with Qt 6. External article extraction also needs Qt WebEngine. Feeds, self-posts and comments work without it.

| Device | Compatibility |
|---|---|
| InkPad Color 3 (PB743K3) | ✅ Confirmed |
| Era Color (PB700K3) | 🟢 Strong candidate |
| Verse Pro Color (PB634K3) | 🟢 Strong candidate |
| InkPad Color 2 (PB743K2) | 🟡 Possible |
| InkPad 4 (PB743G) | 🟡 Possible |
| Era (PB700) | 🟡 Possible |
| Verse Pro (PB634) | 🟡 Possible |
| InkPad 3 / 3 Pro | 🔴 Unlikely |
| InkPad X Pro / Eo | 🔴 Incompatible (Android) |
| Kindle / Kobo | 🔴 Incompatible |

Tried another model? [Report your results](https://github.com/rosshettel/inkpad-hacker-news/issues/new) with the model, firmware version, and whether feeds, articles, comments and page buttons worked.

## Install

1. Download [HackerNews.zip](https://github.com/rosshettel/inkpad-hacker-news/releases/latest/download/HackerNews.zip) and unzip it on your computer.
2. Connect your reader by USB and choose **PC Link**. Copy `applications/HackerNews.app` into the reader’s `applications` folder, the two `.bmp` files into `applications/icons`, and `system/inkpad-hn` into `system`. Keep the other files in those folders. On macOS, press **⌘⇧.** in Finder to show hidden folders.
3. Eject and open **Applications → HackerNews** in portrait mode. The app asks PocketBook to connect at startup, refreshes the last-viewed feed, and reconnects when downloads need Wi-Fi. Configure a network in the reader’s settings first.

To register the black-and-white **Y** icon in the launcher, follow the [optional icon instructions](DEVELOPMENT.md#launcher-icon).

## Reading

- **Top, New, Best, Ask, Show, Jobs:** Tap a title to read or the count beside it to jump straight to comments. **Refresh** updates the ranking and returns to page one.
- **Articles:** Tap the right or left side to turn pages. **A− / A+** changes the reading size. Switch between **Article** and **Discussion** without losing your place. **Stories** takes you back to the same feed page.
- **Discussions:** Tap **Fold** to collapse a branch, **Parent** to go up a level, or **Next top-level** to skip ahead. An ellipsis in the page count means more replies are available.
- **Offline:** Tap **Save** to pin up to 30 stories. Open the article and discussion pages you want before disconnecting. Images need a connection. **Settings → Clear cache** keeps saved stories and their downloaded text.

Some PDFs, interactive pages and restricted sites may not extract cleanly. Try **Original** to open the link in the system browser where supported.

**Privacy:** The app uses the [public Hacker News API](https://github.com/HackerNews/API) and contacts publishers when you open articles. Reading history, bookmarks, cached content and `startup.log` are stored in `system/inkpad-hn`. To uninstall, close the app and remove that folder, `applications/HackerNews.app`, its icons and any custom launcher entry.

[Build and troubleshooting](DEVELOPMENT.md) · [MIT license](LICENSE). Adapted from [InkPad Times](https://github.com/rosshettel/inkpad-nytimes). Includes [Mozilla Readability](https://github.com/mozilla/readability) under [Apache 2.0](Apache-2.0.txt) ([notice](vendor/LICENSE.md)). Independent of Hacker News, Y Combinator and PocketBook. The license excludes third-party content and trademarks.
