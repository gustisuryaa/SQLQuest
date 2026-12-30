# SQLQuest

Learn SQL joins on iPhone, iPad and Mac by following individual rows through a query. Switch the join type, inspect the generated SQL, and see why a student without a club disappears or returns with a `NULL` value.

**Swift 6 · SwiftUI · iOS and iPadOS 16+ · macOS 13+ · 28 practice quests · Offline lessons**

![Explore on Mac with LEFT JOIN selected and Carol highlighted in both the results and source data.](docs/images/joins.png)

*SwiftUI previews rendered on macOS. Compact and split layouts show app content at different widths. System navigation and window toolbars are omitted.*

## Explore the same data three ways

<p align="center">
  <img src="docs/images/compact.png" width="31%" alt="Compact LEFT JOIN with Carol and a NULL club">
  <img src="docs/images/dark.png" width="31%" alt="Dark appearance with RIGHT JOIN keeping Chess Club">
  <img src="docs/images/tutor.png" width="31%" alt="Offline Tutor tracing Carol through two joins">
</p>

Try this first in **Explore**.

1. Choose **INNER**. Alice and Bob have matching club records. Tap a result to inspect the source rows.
2. Switch to **LEFT**. Carol appears because her student record is kept even though no club has ID 3.
3. Switch to **RIGHT**. Chess Club appears because the club with ID 4 has no matching student.

Open **Show SQL** on a narrow screen or look beside the diagram on a wider one. Copy the query to study it elsewhere.

```sql
SELECT s.id, s.name, c.club_name
FROM Students s
LEFT JOIN Clubs c
ON s.id = c.id;
```

The example tables deliberately share an ID for matching records. **View data** lets you inspect both tables. The plain-English selector recognizes phrases such as `all students`, `all clubs`, and `only matched`. It uses local keyword matching.

## Follow a row through two joins

![Split layout with four intermediate rows, the generated SQL and three final rows.](docs/images/three-tables.png)

**3 Tables** connects `Students` to `Enrollments`, then joins that result to `Courses`. Each step has its own selector. Try **LEFT** followed by **INNER**. Check the intermediate result to find Carol among four rows. The second join removes her, leaving three rows. Alice still appears twice because she enrolled in two courses.

## Practice

![The active quest and the answer choices for The Ghost Clubs.](docs/images/practice.png)

**Practice** has five difficulty levels and four question formats.

| Format | What you do |
| --- | --- |
| Multiple Choice | Pick the join that meets a reporting requirement. |
| SQL Builder | Fill in the missing join in a query. |
| Reverse Engineer | Infer the join from a result table. |
| Sequence Order | Arrange SQL clauses into an executable statement. |

A correct answer earns 100 XP. A hint costs 20 XP from that award. Answer with more than half the time left for 30 extra XP. The streak counts consecutive correct answers. After a mistake, choose **Ask Tutor to explain** to review the question or **Try again** to repeat it.

The timer pauses when you leave Practice, switch apps or open the confirmation dialog to change questions. Cancel the switch to resume the same question.

## Tutor

Try asking “Why does Carol disappear after the second JOIN?” in the default three-table example. The offline reply keeps the two steps as they were when you asked. Open **3 Tables**, change the second JOIN to **LEFT**, and ask again to compare.

**Tutor** starts in offline simulation mode. It uses prepared explanations and practice scenarios. No account, network connection or API key is required for the built-in lessons.

## Run locally

For iPhone and iPad, use a Mac with an iOS SDK and a Swift 6 capable version of Xcode, or a compatible version of Swift Playgrounds. The app has no third-party package dependencies.

```sh
git clone https://github.com/gustisuryaa/SQLQuest.git
cd SQLQuest
open -a Xcode SQLQuest.swiftpm
```

In Xcode, select an iPhone or iPad simulator running iOS 16 or later and press **⌘R**. For a physical device, select your own signing team if prompted. In Swift Playgrounds, open the [app package](SQLQuest.swiftpm) and choose **Run**.

For macOS, run `swift run SQLQuest` from the repository root. The root package builds the same SwiftUI sources as the iOS app. If Command Line Tools lack SwiftUI macros for the default SDK and MacOSX26.5.sdk is installed, use `swift run --sdk /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk SQLQuest`.

The interface uses tabs in compact widths and a sidebar in regular widths. Large accessibility text switches result tables to labeled fields. The diagrams include VoiceOver descriptions and respect Reduce Motion.

## Data and privacy

- **Progress** uses local `AppStorage` for XP, streak and completed quest IDs. **Practice → Practice settings → Reset progress** asks for confirmation before erasing these values.
- **Upgrading** preserves XP and streak. Older builds saved random completion IDs without a question mapping. Those IDs remain stored until reset, but cannot be matched reliably to individual quests. New completions use stable IDs.
- **Optional live tutoring** is available under **Tutor → … → Configure API key**. The key stays in memory for the session. Live requests send your question, conversation history and learning context to Anthropic. Clear the chat before enabling the API to keep earlier offline messages private. Select **Use offline simulation** to remove the key from the session. Never commit an API key.

## Verification

On macOS with Swift 6 and SQLite 3.39 or newer, run the following from the repository root.

```sh
sh verify.sh
```

The [verification suite](verify.swift) compares the Swift results for all 12 JOIN combinations against an in-memory SQLite database. It also exercises all 28 quests, answer ordering, scoring, persistence, source-row selection, pausing during quest changes, timeout behavior, late submissions, reset and offline Tutor history. Tests use an isolated preferences suite and do not call the live API.

For manual checks, try compact and regular widths, iPad Split View, dark mode, large text, VoiceOver and Reduce Motion. Switch tabs during a timed question, review a missed quest in Tutor, and relaunch after completing a quest to verify progress.

## Source guide

| Area | Entry points |
| --- | --- |
| App and navigation | [MyApp](SQLQuest.swiftpm/MyApp.swift), [MainView](SQLQuest.swiftpm/MainView.swift) |
| Shared UI and tables | [DesignSystem](SQLQuest.swiftpm/DesignSystem.swift), [DataModels](SQLQuest.swiftpm/DataModels.swift) |
| Join logic | [JoinViewModel](SQLQuest.swiftpm/JoinViewModel.swift), [MultiTableViewModel](SQLQuest.swiftpm/MultiTableViewModel.swift) |
| Visualization | [ExplorationView](SQLQuest.swiftpm/ExplorationView.swift), [VennDiagramView](SQLQuest.swiftpm/VennDiagramView.swift), [ThreeWayVennView](SQLQuest.swiftpm/ThreeWayVennView.swift), [DataFlowOverlay](SQLQuest.swiftpm/DataFlowOverlay.swift) |
| Practice | [Question bank](SQLQuest.swiftpm/QuestModel.swift), [QuestView](SQLQuest.swiftpm/QuestView.swift), [QuestChallengeView](SQLQuest.swiftpm/QuestChallengeView.swift), [QuestViewModel](SQLQuest.swiftpm/QuestViewModel.swift), [GameProgressViewModel](SQLQuest.swiftpm/GameProgressViewModel.swift) |
| Tutor | [AITutorView](SQLQuest.swiftpm/AITutorView.swift), [AITutorViewModel](SQLQuest.swiftpm/AITutorViewModel.swift) |

## License

This repository does not currently include a license file.
