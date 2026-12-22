>**Important:** If you're migrating from the older version (Next JS), disable your PIN before upgrading. Running the new version with a PIN still enabled will cause data to fail to load, and you'll have to manually fix the settings table in the database. If you're new here, no action needed. Please look into the release page for more information.

# Personal Diary

### Why Another Journaling App? Right?

Honestly, I'm not sure either. I tried a bunch of journaling apps, but I always felt pressured to write regularly. Every app seems obsessed with returning users, streaks, and push notifications. Eventually, I had enough. That's when I switched completely to Obsidian, and I loved it. I still do. But something always felt missing.

Don't get me wrong. Obsidian is an incredible tool with unmatched customization options. Still, I wanted something more personal. So I decided to design the kind of app I had in my mind. I explored the journaling app space and came up with a simple concept. But back then, I was still just a designer. I couldn't bring it to life. I even thought of open-sourcing the design, but the pressure to organize it all made me postpone it… and two years just slipped by.

Then large language models started getting really capable, and in just one day, I managed to build the skeleton of this platform.

This app is a local-first, private journaling tool designed for personal use only. All your data is stored in a local SQLite database (`sqflite_common_ffi`). Individual journals and letters can be exported as .md (Markdown) files, but the main application data stays within the local database. Nothing is ever sent to or stored on any remote server. Your thoughts remain entirely private on your device. The goal of this project is to provide a simple, fast, and customizable journaling experience. By keeping everything local, you have full ownership and control over your data. Oh and another thing. Since you have full database access, you can just create your own version of a journaling app. You are not tied to this UI. This is the freedom of choice. You don't need to deploy or host anything. Everything runs on your own computer.

To prevent data corruption and data loss, please back up your database occasionally and save it in a secure location, cloud or local - your choice. Your data, your responsibility.

#### Technology Stack
- **Framework:** Flutter (Windows Desktop)
- **Language:** Dart 3.x
- **Database:** SQLite via `sqflite_common_ffi` (Local file-based)
- **Icons:** Phosphor Icons (`phosphoricons_flutter`)
- **State Management:** Riverpod (`flutter_riverpod`)
- **Routing:** GoRouter
- **Encryption:** AES-256-GCM + Argon2id (RFC 9106)


### Disclaimer
I'm a designer who had an idea and used LLMs to bring it to life. This is a completely vibe-coded app, which means the code was built iteratively through prompting (thanks to Google AI, Claude, DeepSeek, and others). Since I've built multiple projects this way, I know what to expect, what not to expect, and what to change when something goes wrong or when to just restart things. I tested this in multiple ways and even used it for a few months. No issues found so far. If you encounter a bug, the best course of action is to review the code (using any LLM or by yourself) or restart the application. If you suspect data corruption, you can inspect the journal.db file in the storage folder using any DB browser or you can use my [SQLite DB Viewer](https://github.com/romiojoseph/sqlite-db-viewer/releases). As a last resort, deleting the journal.db file will reset the application to a clean state but all journal entries will be lost.


### Release
- **0.1.0:** Shared the first public version on 4th December 2025. I used it regularly since then and noticed a few issues and other things I wanted to improve.
- **2.1.0:** Last stable Next JS version. A lot has changed, including layouts, and I\'ve added a feature to write letters. I noticed there's demand for this kind of features, browsing forums made one thing clear: people like writing letters to get things off their mind and reflect on them. I also changed PIN-based security to passphrase-based encryption to make the application more secure and private. If you plan to upgrade, please take a backup of your db. I have tried my best to not mess up, but things can go wrong.
- **3.0.0:** Complete migration to Flutter. Changed the design too while adding more functionalities. Make sure to take backup of the DB before migrating.

### Core Philosophy
The whole point of this project is **data ownership and privacy**.
* **100% Local:** All data, including journal entries, follow ups, letters, tags, and settings, is stored in a single database file on your computer. Nothing is ever sent to a remote server or the cloud.
* **Offline First:** The application works perfectly without an internet connection.
* **Full Control:** You have direct access to your data file and can back it up, move it, or inspect it as you see fit.


### Getting Started
1. Ensure you have the [Flutter SDK](https://docs.flutter.dev/get-started/install) installed (Dart 3.x, Windows Desktop support enabled).
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Build the application:
   ```bash
   ./build
   ```

### How It Works
#### The Database
**This is the most important part of the application.** Please make sure this file is in the `gitignore`.

* All of your journal entries, tags, follow-ups, and letters are stored in a single file located at:

    ```
    /storage/journal.db
    ```

* **This file is your journal.** It is critical that you back up this file regularly to prevent data loss. If you move the project to a new computer, you must move this file along with it.
* Deleting this file will completely reset the application to a fresh start.

#### Tag Management
Tags are stored and read from the database (`/storage/journal.db`) in the `tags` table.

The `assets/data/*.json` files are used as a seed source:
* On startup, the app seeds tags from `assets/data/` into the database (insert/update, no duplicates).

Mood `type` values used across the app:
* `mood`
* `activity`
* `people`
* `place`


### Security & Encryption
The application uses passphrase-based vault encryption:
*   **Key Derivation:** The 32-byte encryption key is derived from your passphrase using **Argon2id** (RFC 9106), with legacy support for **PBKDF2-HMAC-SHA256** (100,000 iterations, 32-byte salt).
*   **Data Encryption:** Sensitive data (journal entries, follow-ups, letters, drafts) is encrypted using **AES-256-GCM** via `pointycastle` in Dart.
*   **Session Management:**
    *   `VaultProvider` tracks your active vault session and automatically locks when the session expires.
    *   `VaultTimer` displays a live countdown of your remaining session time with quick extend and lock controls.
*   **There is no "Forgot Passphrase" feature.** If you lose your passphrase, you will not be able to access your encrypted journals or letters.

### Typography
*   **Google Sans** (Default)
*   **Shantell Sans**
*   **Playpen Sans**