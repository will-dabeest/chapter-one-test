# Take-home test: Flashcards

## Description

This is the start of a simple flashcards app designed to help early learners of English to identify some common English
phonics sounds.

The app has two components:

* a Rails-based API
* a React-based front-end

See [Installation](#installation) for instructions on setting up the app.

In its current state, the app requests a list of levels from the server and creates a dropdown list of levels. When a
level is selected, the app requests a list of flashcards for that level and displays them. Clicking on a flashcard
displays it in larger size underneath all the flashcards.

Along with the flashcard display are two buttons: **Needs Work** and **Got It**. These are not currently hooked up to
any functionality.

## Your tasks

### 1. Update the existing app

Implement the **Needs Work** and **Got It** buttons so that they record the user's response to the flashcard.

When the user clicks either of the buttons, the app should:

* Color the flashcard in the levels list according to the user's response (green for **Got It**, red for **Needs Work**).
* Send a request to the server to record the user's response.

The endpoint to update the server does not exist yet. Create one that records the user's response in the `status` field
of the relevant word part record.

When refreshing the page or selecting a different level, the app should correctly colour the user's responses in the
list of word parts.

### 2. Add new functionality

Add the ability to track study sessions, so users can see their progress over time.

When a user starts studying flashcards for a level, the app should record:

- When they started the session
- Which flashcards did they review
- Whether they clicked **Got It** or **Needs Work** for each flashcard
- When they finished the session

You will need to:

1. **Create the necessary database tables** to store study sessions and the flashcards reviewed in each session.

2. **Implement API endpoints** to:

   - Start a new study session for a level
   - Ensure that flashcard reviews are associated with the correct session
   - End a study session
   - Retrieve session details, including:
     - How long did the session last
     - How many flashcards were reviewed
     - What percentage were marked as Got It

3. Add appropriate validations to ensure data integrity.

4. Write tests for your models and endpoints.

**The React frontend does not need to be updated for this task.** Focus on building a robust API that could support a
future "Progress" page in the application.

## Installation

From the [repository's main page](https://github.com/innovationsforlearning/takehome-test), click the green
**Use this template** button and create a pristine copy of the repository in your own GitHub account.

Alternatively, you may use [this link](https://github.com/innovationsforlearning/takehome-test/archive/refs/heads/main.zip) 
to download a ZIP file of the repository.

**Please do not fork the repository.**

You will find the Rails API in the `server` directory and the React front-end in the `client` directory.

### Setting up the Rails app

```shell
$ cd server && bundle install && bin/setup
```

NB: The app's `.ruby-version` is currently set to Ruby 3.4.4. If you don't have this version installed, you can change
the `.ruby-version` file to a version you have installed.

### Setting up the React app

```shell
$ cd client && npm install
```

## Running the app

Both client and server apps will need to running for the app to work, e.g.:

```shell
# Rails
server$ bin/dev
# React
client$ npm run dev
```

## Implementation notes

The sections above are the original brief. This section covers what I built for both tasks, and why.

### API

| Method | Path | What it does |
|---|---|---|
| `GET` | `/phonics_levels` | Lists the levels, each with a `word_part_count`. Optional `min_level` and `order_by` (`level_number` or `id`). |
| `GET` | `/phonics_levels/:phonics_level_id/word_parts` | Lists a level's word parts in `position` order. Optional `search` matches part of the label. |
| `PATCH` | `/word_parts/:id` | Saves a word part's status (Task 1). Body: `{"word_part":{"status":"mastered"}}`, where `status` is `mastered`, `needs_work` or `null`. Returns the word part. |
| `POST` | `/phonics_levels/:phonics_level_id/study_sessions` | Starts a study session for the level (201). It takes no body, because the server sets the start time. |
| `GET` | `/phonics_levels/:phonics_level_id/study_sessions` | Lists the level's sessions, newest first. |
| `POST` | `/study_sessions/:study_session_id/reviews` | Saves the answer for one card. Body: `{"review":{"word_part_id":1,"result":"mastered"}}`, where `result` is `mastered` or `needs_work`. Returns 201 for a new card, or 200 when it replaces an earlier answer. |
| `PATCH` | `/study_sessions/:id/finish` | Ends the session. Calling it again keeps the first end time. |
| `GET` | `/study_sessions/:id` | Returns the session. |

Every study session endpoint returns the session in this shape, and the list returns an array of them:

```json
{
  "id": 1,
  "phonics_level_id": 1,
  "started_at": "2026-12-02T10:00:00.000Z",
  "ended_at": "2026-12-02T10:01:30.000Z",
  "duration_seconds": 90,
  "reviewed_count": 2,
  "mastered_count": 1,
  "mastered_percentage": 50.0,
  "reviews": [
    { "word_part_id": 1, "result": "mastered", "updated_at": "2026-12-02T10:00:30.000Z" },
    { "word_part_id": 2, "result": "needs_work", "updated_at": "2026-12-02T10:00:45.000Z" }
  ]
}
```

Errors:

- **404** `{"error": "..."}` for an unknown level, word part or session in the URL.
- **422** `{"errors": {"field": ["message"]}}` when validation fails: an unknown status or result, an unknown card, a
  card from another level, or an answer to a finished session. An unknown card is 422, not 404, because the session in
  the URL exists and only the body is wrong.
- **400** `{"error": "..."}` when the body lacks the `word_part` or `review` object, for example an empty body.

### Metric definitions

- **Cards reviewed** (`reviewed_count`): the number of different cards answered in the session. Answering a card again
  replaces the earlier answer, so only the last answer for each card counts.
- **Percentage Got It** (`mastered_percentage`): `mastered_count / reviewed_count × 100`, rounded to one decimal place.
  It is `null` until a card is answered, because 0% would wrongly say every answer was Needs Work.
- **Duration** (`duration_seconds`): the time from `started_at` to `ended_at`, rounded to whole seconds. It is `null`
  while the session is open.

### Design decisions

- **Fix the starter code first.** Before building either task, I fixed these defects in the existing code:
  - SQL injection in the word part search and in the levels list (now bound parameters, plus an allowlist for
    `order_by`).
  - Word parts weren't ordered by `position`, and the spec for it passed only because of insert order.
  - One extra query per level to count word parts (now one grouped count).
  - The client called the status `needs_practice` while the server called it `needs_work`, which would have broken the
    colours after a refresh.
  - The Vite proxy didn't forward `/word_parts`.
  - The selected card was a stale copy, the Needs Work button turned green on hover, and a client spec failed.
- **The database enforces the data rules, not only the models.** NOT NULL columns, CHECK constraints on the status and
  result values and on `ended_at >= started_at`, foreign keys, and a unique index on (session, card) hold even for
  writes that skip validations. The models repeat the rules so the API can return a readable 422. Two rules need other
  tables, so only the model checks them: the card must be in the session's level, and the session must not be finished.
- **The server sets every timestamp.** Starting a session takes no body, and finishing sets `ended_at` only once. A
  client clock can't produce a wrong or negative duration.
- **Stats are computed when read, not stored.** Each response counts the session's answers, so there are no stored
  totals to drift out of step.
- **Each action has one write path, inside a transaction.** Every answer goes through `StudySession#record_review!`,
  which saves the answer and the card's status together, or neither.
- **A session answer also updates the card's `status`,** so the colours in the app show the latest answer, whether it
  came from the buttons or from a session.
- **One status vocabulary.** `WordPart::STATUSES` (`mastered`, `needs_work`) backs both the card status and the session
  answer, and the client's `WordPartStatus` type uses the same two values.
- **The card changes colour at once.** If the save fails, it goes back to its previous colour and an error appears.
  The list holds the only copy of each card, so the list and the large card always agree.

### Limits and next steps

- `word_parts.status` is one global column, because the app has no users. With users, each user would have their own
  status for each card, and their own sessions.
- A session nobody finishes stays open, and its duration stays `null`. A scheduled job could close sessions that have
  been idle for a while.
- Each session keeps only the last answer for each card, not every click.
- The session list isn't paginated, so a level with many sessions returns all of them.
- No client code calls the study session endpoints yet. A Progress page would also need a `/study_sessions` entry in
  the Vite proxy (`client/vite.config.ts`).
- In the seed data, `position` starts at 0, and `wp` in level 4 is probably a typo. `word_parts.position` can still be
  null in the database.

### CI

GitHub Actions (`.github/workflows/ci.yml`) runs on every pull request and every push to `main`. The server job runs
RSpec, Brakeman and RuboCop. The client job runs ESLint, the TypeScript and Vite build, and Vitest. A ruleset on `main`
requires both jobs to pass before a merge.

Next steps for CI and deployment:

- Upgrade the dependencies, then add `bundler-audit` and `npm audit` to CI. Both fail on the starter lockfiles today
  (Rails, rack, puma and nokogiri among the gems), and fixing that is a broad upgrade unrelated to the tasks.
- `server/Dockerfile` builds with Ruby 3.2.0, but the app uses Ruby 3.4.4.
- The Kamal deploy config (`server/config/deploy.yml`) is still the generated placeholder, so nothing deploys.

# Submitting your work

Either:

* Upload your amended application to a public repository on your GitHub account; or
* Save it as a ZIP file, ensuring that the `.git` directory is included, and email it to your contact.

> [!NOTE]
>
> **Chapter One assessors:** Please refer to the [assessors' notes][an] on Google Drive.

[an]: https://docs.google.com/document/d/1lIdLigqrOOtEvvWsUbzplrFNRqDMNaPOp8wspphBEtc/edit?usp=sharing
