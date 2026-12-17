# Consortium Architecture

## Architectural style

Consortium uses a feature-first structure with Clean Architecture layers inside features. New feature work must follow the dependency direction:

```text
Presentation -> Domain <- Data
                   ^
                   |
             App composition
```

- **Presentation** contains Flutter pages, widgets, state, navigation, and UI-only validation.
- **Domain** contains business entities, repository contracts, and use cases. It must not import Flutter, Firebase, or other infrastructure packages.
- **Data** contains Firebase/data-source adapters, DTO mapping, and repository implementations. It implements the contracts defined by the domain layer.
- **Core** contains application composition, platform configuration, theme, and reusable UI/infrastructure shared across features.

## Current structure

```text
lib/
├── main.dart
├── core/
│   ├── app/
│   │   ├── app_dependencies.dart       # Composition root for use cases
│   │   └── consortium_app.dart
│   ├── config/                        # Firebase platform options
│   ├── services/                      # Legacy adapters; migrate feature by feature
│   ├── theme/
│   └── widgets/
└── features/
    ├── auth/
    │   └── presentation/
    ├── hod/
    │   └── presentation/
    ├── shared/
    │   ├── data/
    │   │   ├── datasources/
    │   │   └── repositories/
    │   ├── domain/
    │   │   ├── repositories/
    │   │   └── usecases/
    │   └── presentation/
    ├── student/
    │   └── presentation/
    └── teacher/
        └── presentation/
```

## Implemented Clean Architecture flows

### Timetable reading

1. `TimetableScreen` and `TodaySchedulePreview` call a use case from `AppDependencies`.
2. `GetCurrentUserTimetable` / `GetCurrentUserTimetableProfile` depend on the `TimetableRepository` domain contract.
3. `TimetableRepositoryImpl` implements that contract and delegates to `TimetableDataSource`.
4. The data source currently adapts the established `TimetableService` Firestore queries. This preserves existing query, semester, session, and sorting behavior while creating a seam to replace the legacy service with a direct Firebase data source later.

### Current-user profile

1. Profile and settings screens call `GetCurrentUserProfile` through `AppDependencies`.
2. `UpdateCurrentUserProfile` handles profile updates.
3. The domain `UserProfileRepository` contract is implemented by `UserProfileRepositoryImpl`.
4. `UserProfileDataSource` adapts the existing `UserProfileService` persistence methods.

The profile and timetable repositories map existing Firestore-shaped maps into `UserProfile` and `TimetableEntry` domain entities. `toMap()` exists only as a temporary presentation adapter while older widgets are migrated to typed property access.

## Dependency rules

- Presentation may import domain use cases and shared UI. It must not issue Firestore queries or import Firebase SDKs.
- Domain may import only Dart libraries and other domain code. Never import `material_ui`, Flutter, Firebase Auth, or Cloud Firestore here.
- Data may import domain contracts and infrastructure SDKs. Repository implementations belong here, not in presentation.
- `AppDependencies` is the composition root. Instantiate repositories and use cases here; do not create Firebase clients inside widgets.
- A repository interface belongs in `domain/repositories`; its Firebase implementation belongs in `data/repositories`.
- A use case represents one application action and should remain small and independently testable.
- Keep feature-specific code inside its feature. Move code to `core` only when it is genuinely shared.

## Migration status

The timetable and current-user profile read/update flows use typed domain entities, repository contracts, data adapters, repository implementations, and use cases. Other established workflows still use the compatibility services in `core/services` so this refactor does not silently change authentication, Firestore writes, notifications, meeting booking, timetable imports, or account-management behavior. Migrate each remaining workflow by introducing its domain contract and use cases, adding a data implementation, then switching its presentation call sites. Do not delete a compatibility service until all consumers have moved and regression tests cover its behavior.

## Adding a new feature

1. Create `features/<feature>/domain/entities` for typed business objects.
2. Define repository interfaces in `domain/repositories`.
3. Add one use case per application action in `domain/usecases`.
4. Implement Firebase/API access in `data/datasources` and repository adapters in `data/repositories`.
5. Register the repository and use cases in `core/app/app_dependencies.dart`.
6. Make presentation depend on use cases, not Firebase SDKs or data sources.
7. Update `docs/FIRESTORE_SCHEMA.md` and Firebase rules/index documentation when persistence changes.
8. Add unit tests for use cases/repositories and widget tests for presentation behavior.

## UI conventions

- Use `package:material_ui/material_ui.dart` for Material widgets; do not reintroduce the deprecated `package:flutter/material.dart` import.
- Use `AppNavigationBar` for compact mobile navigation and keep destination labels short.
- Use `RefreshActionButton` for consistent refresh controls; use pull-to-refresh for long scrollable content where appropriate.
- Keep control spacing, labels, and empty/loading/error states consistent across role dashboards.
