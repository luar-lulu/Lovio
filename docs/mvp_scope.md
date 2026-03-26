# Sweet Relationship MVP Scope

## Product decision

This repository should implement a beta-first V1, not the full PRD at once.

The first usable beta should optimize for:

- stable registration and couple binding
- visible relationship homepage with placeholder insights
- shared/private recording flows
- one checklist module
- one calendar flow
- extensible data model for later AI and game modules

## Recommended beta scope

### In

- Auth: email magic link or OTP
- Relationship binding: create relationship, invite code, join relationship
- Profile: nickname, avatar, city, wallpaper
- Home:
  - relationship days
  - weather card
  - quick actions
  - trend chart with deterministic score calculation
  - weekly sweet moments
  - suggested communication topics
- Record:
  - diary
  - whisper note
  - mood log
  - music share link
- Lists:
  - movie list
  - recommendation list for restaurant/travel
- Calendar:
  - anniversary
  - birthday
  - meeting day
  - period record
  - custom event
- Growth:
  - experience points
  - level display

### Deferred after beta core is stable

- mini games
- AI-generated relationship portrait
- AI judge with image and voice input
- unlock cosmetics
- advanced reminder logic
- multi-image upload

## Why this cut

Your current PRD mixes three layers:

- core couple utility
- retention features
- AI differentiation

The core utility layer should ship first. Without stable couple binding, logging, visibility control, and a compelling homepage, the AI layer will not have enough structured data to produce useful output.

## Beta milestone definition

Beta is considered ready when two invited users can:

1. sign in
2. bind as a couple
3. write shared and private records
4. add list items and calendar events
5. see a populated homepage without dead ends

## Phase order

1. Foundation
2. Relationship setup
3. Homepage with deterministic placeholder insights
4. Recording flows
5. Lists and calendar
6. Growth points
7. AI integration
