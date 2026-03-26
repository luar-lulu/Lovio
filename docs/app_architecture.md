# Sweet Relationship App Architecture

## Stack decisions

- Framework: Flutter
- State management: Riverpod
- Routing: `go_router`
- Backend: Supabase Auth + Postgres + Storage
- Local cache: Hive or Isar in a later phase, not required for initial online-first beta

## Why Riverpod

Riverpod fits this product better than `provider` or BLoC for the initial build:

- dependency graph is explicit
- async state for auth/profile/home cards is straightforward
- testability is better for repositories and use cases
- feature modules can stay isolated without global singleton sprawl

## Project layout

```text
lib/
  app/
    app.dart
    router/
      app_router.dart
    theme/
      app_theme.dart
    config/
      env.dart
      feature_flags.dart
  core/
    error/
    network/
    utils/
    widgets/
  features/
    auth/
      data/
      domain/
      presentation/
    relationship/
      data/
      domain/
      presentation/
    home/
      data/
      domain/
      presentation/
    records/
      data/
      domain/
      presentation/
    lists/
      data/
      domain/
      presentation/
    calendar/
      data/
      domain/
      presentation/
    growth/
      data/
      domain/
      presentation/
    profile/
      data/
      domain/
      presentation/
  shared/
    models/
    enums/
    providers/
main.dart
```

## Route map

### Shell tabs

- `/home`
- `/records`
- `/lists`
- `/profile`

### Nested pages

- `/auth/sign-in`
- `/auth/verify`
- `/relationship/onboarding`
- `/relationship/invite`
- `/relationship/join`
- `/records/diary/new`
- `/records/whisper/new`
- `/records/mood/new`
- `/records/music/new`
- `/lists/movie`
- `/lists/recommendation`
- `/calendar`
- `/calendar/event/new`
- `/profile/edit`
- `/profile/settings`

## Core entities

### UserProfile

- id
- authUserId
- nickname
- avatarUrl
- city
- wallpaperUrl
- timezone
- createdAt

### Relationship

- id
- type
- status
- inviteCode
- startDate
- createdBy
- createdAt

### RelationshipMember

- id
- relationshipId
- userId
- role
- joinedAt

### RecordVisibility

- self
- couple

### DiaryEntry

- id
- relationshipId
- authorId
- visibility
- content
- imageUrl
- tags
- createdAt

### WhisperEntry

- id
- relationshipId
- authorId
- visibility
- content
- imageUrl
- createdAt

### MoodEntry

- id
- relationshipId
- authorId
- moodKey
- customLabel
- note
- visibility
- createdAt

### MusicShare

- id
- relationshipId
- authorId
- songTitle
- sourceUrl
- note
- visibility
- createdAt

### MovieItem

- id
- relationshipId
- title
- reason
- status
- creatorId
- createdAt

### RecommendationItem

- id
- relationshipId
- category
- title
- reason
- creatorId
- status
- createdAt

### CalendarEvent

- id
- relationshipId
- creatorId
- type
- title
- eventDate
- isShared
- note
- reminderEnabled

### ExperienceLog

- id
- userId
- actionType
- points
- createdAt

## Home page aggregation

Homepage should not query raw tables directly from UI. Use one aggregator use case:

- `GetHomeDashboardUseCase`

It composes:

- relationship summary
- weather snapshot
- trend points
- sweet moments
- communication prompts
- quick actions

## Initial feature flags

- `aiProfileEnabled = false`
- `aiJudgeEnabled = false`
- `miniGamesEnabled = false`
- `privateVaultEnabled = false`

## Phase 0 and 1 plan

### Phase 0

- create Flutter app shell
- configure theme tokens and router shell
- wire Supabase client
- create auth guard
- set up feature folders and repository interfaces
- define base models and enums

### Phase 1

- user profile onboarding
- relationship creation
- invite code join flow
- profile edit page
- relationship summary card

## Suggested first widgets

- `SweetScaffold`
- `SweetCard`
- `PrimaryGradientButton`
- `EmptyStateView`
- `AsyncValueView`
- `RelationshipTrendCard`
- `QuickActionGrid`
