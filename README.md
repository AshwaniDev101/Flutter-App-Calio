# <img src="assets/icons/app_icon.png" alt="Calio Logo" width="32" align="center" /> Calio

A cross-platform calorie and meal tracking app for mobile, desktop, and web, built from the ground up to be offline-first, fast, and deeply customizable.

I built Calio because most calorie trackers feel cluttered, lock basic analytics behind paywalls, or break when you go offline. Calio pairs a reactive local SQLite database with multi-zone calorie visualization, an effective-date goal timeline, a built-in BMR/TDEE calculator, and seamless real-time Firebase cloud sync across your devices.

<!-- Tech Stack & Architecture -->
![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?logo=Flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%230175C2.svg?logo=dart&logoColor=white)
![Riverpod](https://img.shields.io/badge/Riverpod-0052CC?logo=dart&logoColor=white)
![Provider](https://img.shields.io/badge/Provider-4CAF50?logo=dart&logoColor=white)
![MVVM](https://img.shields.io/badge/MVVM-8A2BE2)
![SQLite](https://img.shields.io/badge/Drift_SQLite-%2307405e.svg?logo=sqlite&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-%23039BE5.svg?logo=firebase&logoColor=white)
![Google Auth](https://img.shields.io/badge/Google_Auth-4285F4?logo=google&logoColor=white)

---

## Screenshots

### Home Workspace & Cloud Sign-In

| Desktop | Mobile |
| :---: | :---: |
| <img src="docs/screenshots/windows/window_homepage.jpg" alt="Calio Desktop Workspace" width="1000"/> | <img src="docs/screenshots/mobile/homepage.jpg" alt="Calio Mobile Homepage" width="240"/> |

| Desktop | Mobile |
| :---: | :---: |
| <img src="docs/screenshots/windows/google_signin_homepage.jpg" alt="Calio Desktop Homepage with Google Sign-In" width="1000"/> | <img src="docs/screenshots/mobile/google_signin_homepage.jpg" alt="Calio Mobile Homepage with Google Sign-In" width="240"/> |

Calio adapts across desktop and mobile: the desktop workspace uses a split-pane layout (with persisted window dimensions), while the mobile layout organizes your daily multi-zone calorie progress bar, compact heatmap, Google account sync status, and searchable food log into a vertical flow.

---

### Food Logging & Calorie Goal Configuration

| Desktop | Mobile |
| :---: | :---: |
| <img src="docs/screenshots/windows/create_edit_popup.jpg" alt="Add or Edit Food Dialog (Desktop)" width="1000"/> | <img src="docs/screenshots/mobile/create_edit_popup.jpg" alt="Add or Edit Food Dialog (Mobile)" width="240"/> |

Log or edit food entries with calories, serving measurements, prices, and notes.

<p align="center">
  <img src="docs/screenshots/windows/calio_configure.jpg" alt="Calorie Thresholds Configuration (Desktop)" width="1000"/>
</p>

<p align="center">
  <img src="docs/screenshots/windows/calio_configure_bottom.jpg" alt="BMR and TDEE Calculator (Desktop)" width="1000"/>
</p>

| Thresholds Configuration (Mobile) | BMR & TDEE Calculator (Mobile) | Activity & Effective Date (Mobile) |
| :---: | :---: | :---: |
| <img src="docs/screenshots/mobile/calio_configure_1.jpg" alt="Calorie Thresholds Configuration (Mobile)" width="240"/> | <img src="docs/screenshots/mobile/calio_configure_2.jpg" alt="BMR and TDEE Calculator (Mobile)" width="240"/> | <img src="docs/screenshots/mobile/calio_configure_3.jpg" alt="Activity Level and Effective Date Rules (Mobile)" width="240"/> |

Tune your multi-zone calorie bar thresholds manually or let the built-in Mifflin-St Jeor BMR/TDEE calculator compute targets based on your activity level—then apply changes **From Today** (preserving past records) or across **All History**.

---

### History Timeline & Year Heatmap

| Desktop | Mobile |
| :---: | :---: |
| <img src="docs/screenshots/windows/history_page.jpg" alt="Calorie History Timeline (Desktop)" width="1000"/> | <img src="docs/screenshots/mobile/history_page.jpg" alt="Calorie History Timeline (Mobile)" width="240"/> |

| Desktop | Mobile |
| :---: | :---: |
| <img src="docs/screenshots/windows/heatmap_page.jpg" alt="Annual Calorie Heatmap (Desktop)" width="1000"/> | <img src="docs/screenshots/mobile/heatmap_page.jpg" alt="Annual Calorie Heatmap (Mobile)" width="240"/> |

| Historical Date Log (Mobile) |
| :---: |
| <img src="docs/screenshots/mobile/historical_log.jpg" alt="Historical Date Food Log (Mobile)" width="240"/> |

Track long-term consistency with monthly accordions, weekly summaries, a color-coded annual calendar heatmap, and direct drilldowns to inspect or edit past meal logs.

---

### Settings & App Themes

| Desktop | Mobile |
| :---: | :---: |
| <img src="docs/screenshots/windows/settings_page.jpg" alt="Settings Page (Desktop)" width="1000"/> | <img src="docs/screenshots/mobile/settings_page.jpg" alt="Settings Page (Mobile)" width="240"/> |

| Desktop | Mobile |
| :---: | :---: |
| <img src="docs/screenshots/windows/app_themes_page.jpg" alt="App Themes Selection (Desktop)" width="1000"/> | <img src="docs/screenshots/mobile/app_themes_page.jpg" alt="App Themes Selection (Mobile)" width="240"/> |

Manage Google Cloud Sync, toggle relative vs. equal-interval tick spacing on the calorie bar, recover deleted entries from Trash, and switch instantly between **Light Mode**, **Dark Mode**, **Dracula**, and **Ocean Breeze** themes.

---

### Backup & Restore

| Desktop | Mobile |
| :---: | :---: |
| <img src="docs/screenshots/windows/export_page.jpg" alt="Export Backup Page (Desktop)" width="1000"/> | <img src="docs/screenshots/mobile/export_page.jpg" alt="Export Backup Page (Mobile)" width="240"/> |

| Desktop | Mobile |
| :---: | :---: |
| <img src="docs/screenshots/windows/import_page.jpg" alt="Import Backup Page (Desktop)" width="1000"/> | <img src="docs/screenshots/mobile/import_page.jpg" alt="Import Backup Page (Mobile)" width="240"/> |

Full data portability with JSON and scoped CSV exports, plus a pre-import inspection view showing item counts and options for handling timestamps or duplicates.

---

## Features

**Daily Calorie & Meal Logging**
- **Multi-Zone Progress Bar:** Color-coded zones (Under-Consumed, Ideal Goal Range, Above Goal, and Exceeded) with animated transitions and configurable relative or uniform tick spacing.
- **Reusable Food Catalog & Daily Log:** Maintain a personal food depository alongside daily consumed logs with quick quantity adjustments, measurement units, price/currency tracking, and descriptions.
- **Smart Search & Multi-Field Sorting:** Filter foods in real time and sort by Name (`A–Z` / `Z–A`), Calories, Logged Today, or Calorie Density.
- **Historical Date Navigation:** Jump to any previous day from the history timeline or heatmap to inspect or edit past meals.

**Goal Configuration & Analytics**
- **Built-In BMR & TDEE Calculator:** Calculate baseline organ expenditure (BMR) and maintenance calories (TDEE) using gender, age, height, weight, and lifestyle activity levels.
- **Effective-Date Goal Timeline:** Updating calorie goals creates dated rules (`CalorieGoalHistory`) so past heatmaps and day cards keep the exact targets that were active on those dates.
- **History & Heatmaps:** Switch between a structured monthly/weekly timeline view with analytics sheets and a full-year calendar heatmap.

**Cloud Sync, Portability & Recovery**
- **Offline-First with Real-Time Cloud Sync:** Instant local reads/writes backed by Drift (SQLite), automatically synchronized with Cloud Firestore when signed in.
- **Google Sign-In:** Cross-platform authentication across Android, Windows Desktop, and Web.
- **Backup & Restore:** Export complete app snapshots (foods, history, goal rules, and user settings) to JSON or export food/history tables to CSV, with pre-import validation previews.
- **Trash & Safe Recovery:** Soft-delete items to a dedicated Trash page with multi-select restore or permanent deletion.

**Theming & Cross-Platform UX**
- **4 Distinct Themes:** Light Mode, Dark Mode, Dracula, and Ocean Breeze with instant switching and persisted preferences.
- **Adaptive Layouts:** Responsive two-pane desktop layout (`window_manager` state persistence) and thumb-friendly mobile layout.

---

## Technical Implementation

### Tech Stack
- **Framework:** [Flutter](https://flutter.dev/) (Dart SDK `^3.10.7`)
- **State Management:** `flutter_riverpod`, `provider`, `rxdart`
- **Local Database:** `drift` & `drift_flutter` (SQLite), `shared_preferences`
- **Backend & Auth:** `firebase_core`, `cloud_firestore`, `firebase_auth`, `google_sign_in_all_platforms`
- **Desktop & Utilities:** `window_manager`, `file_picker`, `intl`, `uuid`, `logger`

### Architectural Decisions

* **Offline-First Relational Storage with Drift (SQLite):** Rather than relying on raw JSON blobs or online-only Firestore queries, Calio uses a normalized three-table Drift schema (`DepositoryFoods`, `ConsumedFoodHistory`, and `CalorieGoalHistory`) with targeted `@TableIndex` definitions on `consumedAt`, `depositoryFoodId`, `updatedAt`, soft-delete flags, and `cloudSyncStatus`. This keeps daily log streams, search, and full-year heatmap aggregations fast offline.
* **Dependency-Ordered Cloud Sync Pipeline:** `SyncOrchestrator` observes auth state, sync mode, and app lifecycle (`AppLifecycleState.resumed`), debouncing local edits and delegating to `CloudSyncService`. Entities sync through ordered `CloudEntityProcessor` implementations (`UserSettings` → `DepositoryFoods` → `ConsumedFoodHistory` → `CalorieGoalHistory`) with generation guards to prevent stale stream updates across user switches.
* **Time-Accurate Goal History:** Changing a calorie goal shouldn't rewrite the meaning of last month's heatmap. By persisting goal configurations as effective-date rules in `CalorieGoalHistory`, each day resolves the goal thresholds that applied on that specific date, while still letting users backfill all history when desired.
* **Hybrid Reactive State Layer:** Riverpod manages app-wide singletons, database DAOs, theming, user settings, sync orchestration, and backup/trash workflows, while scoped `ChangeNotifier` view models (`CalorieCounterViewModel`, `CalorieHistoryViewModel`) combined with `FoodManager` RxDart streams drive high-frequency UI updates on the home and history screens.

---

### Data & Sync Architecture

#### 1. Offline-First Logging & Debounced Cloud Sync
```mermaid
sequenceDiagram
    autonumber
    actor User
    participant UI as Home / Food Dialog
    participant FM as FoodManager & Repositories
    participant DB as SQLite (Drift DAOs)
    participant Orch as SyncOrchestrator
    participant Cloud as CloudSyncService (Firestore)

    User->>UI: Add / Edit / Log Food
    UI->>FM: Mutate Depository or Consumed Entry
    FM->>DB: Write locally with cloudSyncStatus = pending
    DB-->>UI: Emit updated reactive stream immediately
    FM->>Orch: onDataChanged() -> triggerSync()
    Note over Orch: Debounces rapid edits (300ms)
    Orch->>Cloud: executeFullSync() (if signed in & Cloud mode)
    Cloud->>DB: Query pending rows & push to Firestore
    Cloud->>DB: Mark synced rows
```

#### 2. Multi-Entity Cloud Sync & Realtime Reconciliation
```mermaid
flowchart LR
    A[SyncOrchestrator] -->|Auth + Cloud Mode Active| B[CloudSyncService]
    B --> C1[1. UserSettingsProcessor]
    C1 --> C2[2. DepositoryFoodProcessor]
    C2 --> C3[3. ConsumedFoodProcessor]
    C3 --> C4[4. CalorieGoalProcessor]
    F[(Cloud Firestore)] <-->|Realtime Listeners + Push/Pull| B
    B <-->|Transactional Upserts| D[(Drift SQLite)]
```

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`^3.10.7`)
- Dart SDK (bundled with Flutter)
- Firebase project configuration (`lib/firebase_options.dart`) if building with Cloud Sync enabled

### Setup & Run
1. **Clone the repository**
   ```bash
   git clone <your-repo-url>
   cd calio
   ```
2. **Install dependencies**
   ```bash
   flutter pub get
   ```
3. **Generate Drift database code (if modifying tables or DAOs)**
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```
4. **Run the app**
   ```bash
   flutter run
   ```

---

## Key Dependencies

**Core & State Management**
- [Flutter](https://flutter.dev/) (SDK `^3.10.7`)
- `flutter_riverpod` & `provider` — State management and dependency injection.
- `rxdart` — Reactive stream composition for merged food lists and daily stats.

**Storage & Persistence**
- `drift` & `drift_flutter` — Type-safe, reactive SQLite persistence with indexed queries and migrations.
- `shared_preferences` — Lightweight persistence for theme selection, sort preferences, and desktop window geometry.
- `path_provider` — Platform-specific local database directory resolution.

**Backend & Authentication**
- `firebase_core`, `cloud_firestore`, `firebase_auth` — Real-time cloud synchronization and user data storage.
- `google_sign_in_all_platforms` — Google Sign-In support across mobile, desktop, and web.

**Desktop & Utilities**
- `window_manager` — Desktop window sizing, minimum bounds, and maximized state restoration.
- `file_picker` — Cross-platform JSON/CSV file selection for backup export and restore.
- `intl`, `uuid`, `logger` — Date/number formatting, deterministic entity IDs, and structured logging.

---

# License

This software is free for personal use and modification, but commercial use and selling for profit are strictly prohibited. Thank you
