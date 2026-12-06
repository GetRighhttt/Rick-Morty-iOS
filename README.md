# Rick and Morty for iOS

![Illustrated planets and orbital paths surround a violet wormhole](docs/readme-header.jpg)

A SwiftUI app for exploring Rick and Morty characters, episodes, and locations. Search the portrait grid, follow a character's appearances, and bookmark favorites.

I started this as the iOS companion to my Android Rick and Morty project while learning async networking. I came back to it to replace the character list with a portrait grid and connect the character, episode, season, and location screens.

## Screenshots

| Characters | Character profile | Episode cast |
| :---: | :---: | :---: |
| <img src="docs/screenshots/characters-current.png" width="230" alt="Character portrait grid with name search, a gender filter, and the Show menu in the toolbar"> | <img src="docs/screenshots/profile-current.png" width="230" alt="Rick Sanchez profile with origin, last known location, and episode appearances"> | <img src="docs/screenshots/episode-current.png" width="230" alt="Pilot episode with its air date and character cast"> |

- Open [Show](docs/screenshots/show-current.png) to see the Seasons and Episodes options, or take a look at the [season directory](docs/screenshots/seasons-current.png).
- See the [Citadel of Ricks location](docs/screenshots/location-current.png) and the [welcome screen](docs/screenshots/welcome-current.png).
- See the [earlier character list](docs/screenshots/directory-before.png) for the original layout.

## Features

- Search by name, filter by gender, refresh, or load more characters. The grid stays visible while a new search runs. Clear the search or gender filter from the empty state.
- Open **Show** to browse seasons or episodes. Follow a character's appearances, open an episode's cast, or browse a location's residents.
- Bookmark characters and revisit them in **Saved**. Swipe to remove an entry with an undo option, or clear Saved after confirmation.
- Enter a local profile name on the welcome screen. The Alien Morty splash uses a static image when Reduce Motion is enabled.
- At accessibility text sizes, the home screen gives search its own row and shows characters in compact rows.
- Open show links, share the app, or sign out from **Directory**. Signing out clears the local profile name and keeps bookmarks.

## Architecture and technology

SwiftUI views render state and handle navigation, focus, and transitions. Main-actor view models own search, refresh, pagination, bookmarks, and catalogue requests.

| Area | Implementation |
| --- | --- |
| UI and navigation | SwiftUI, `NavigationStack`, and Dynamic Type |
| Presentation state | MVVM, Combine, and main-actor view models |
| Networking | `URLSession`, Swift concurrency, and `Codable` |
| Services | The Rick and Morty API for characters, episodes, and locations |
| Persistence | `UserDefaults` for bookmarks and `@AppStorage` for the profile name |

Search waits briefly while typing and ignores outdated results. Pagination removes duplicate characters. Failed search updates and refreshes keep the previous results visible and offer a retry.

```text
RickAndMorty/RickAndMorty/
  View/         Characters, profiles, Saved, and the show catalogue
  ViewModel/    Screen state, requests, and bookmark actions
  Service/      API requests and bookmark storage
  Model/        Character records, filters, episodes, and locations
docs/
  screenshots/  App screenshots and earlier layouts
```

## Run locally

Use Xcode on macOS. The app targets iOS 16.1 and later.

```sh
git clone https://github.com/GetRighhttt/Rick-Morty-iOS.git
cd Rick-Morty-iOS
open RickAndMorty/RickAndMorty.xcodeproj
```

Select the `RickAndMorty` scheme and run it on an iPhone or simulator. Set your development team under **Signing & Capabilities** when running on a physical device. Enter a name to open Characters. The app needs internet access for data and portraits. The API requires no key.

## Verification and engineering notes

Build for iOS without signing:

```sh
xcodebuild -project RickAndMorty/RickAndMorty.xcodeproj \
  -scheme RickAndMorty -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
```

For a manual check, type a search while results are visible, clear a search with no matches, open an episode from **Show**, and bookmark a character from their profile. Check the search layout and character rows with an accessibility text size enabled.
