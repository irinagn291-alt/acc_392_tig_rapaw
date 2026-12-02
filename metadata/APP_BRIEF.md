<!-- gf-brief source=565337a3b2dcc8249ebad82c30b3af36815c7c055d35f28b0be2f10f26a19a5c written=2026-12-02T23:57:01+03:00 -->
# Tig Rapaw

## What it is

Tig Rapaw is a creative studio for making short shadow plays with paper animal puppets. It is for people who want to tell a story by arranging scenery, posing and animating puppets, and optionally recording dialogue. Plays can be previewed, exported as movies, and shared through the iOS share sheet.

## Launch and onboarding

The launch screen briefly shows “Tig Rapaw” in gold on a dark background. On first launch, it opens a three-page illustrated introduction with “Tig Rapaw” and “Skip” at the top. The labels below use U.S. English unless a variant is specified.

1. “A tiger made of paper” shows a paper tiger with visible joints. The caption reads “Bend the joints and give your paper tiger a pose.” Tap “Next” to continue.
2. “A shadow grows” shows a larger shadow. The caption reads “Change the light and watch the shadow fill the screen.” Tap “Back” or “Next.”
3. “The curtain opens” shows a curtained stage and the cub. The caption reads “Move the cub onstage and make the first scene yours.” Tap “Back” to return or “Enter the stage” to open “Stage.”

Swiping the illustration also moves between pages or enters the stage from the last page. Three page indicators jump directly to the corresponding page and use the page titles as accessibility labels. “Skip” opens “Stage” from any page. The final curtain animation is skipped when iOS Reduce Motion is enabled. Once the introduction is completed or skipped, cold launches go directly to “Stage.”

## Screens

### “Stage”

The shared header reads “Tig Rapaw.” The bottom bar has “Stage,” “Stories,” and “Journal.” Tapping a tab opens that screen and pauses preview playback. “Stage” shows the play name or, when the name is empty, “Shadow theater.” British, Canadian, and Australian English use “Shadow theatre.” Beside the title is “Wide shot,” “Close-up,” or “One shadow,” depending on the scene and play.

- The curtained “Stage preview” shows the scenery, light, puppets, and any on-screen title at the current playhead position. Each onstage puppet has a position handle labelled with its puppet name for accessibility. Tap it to select the puppet and preview the current pose. Drag it to move that pose. Its accessibility hint is “Drag to move the puppet on the stage.”
- The icon-only “Play” and “Pause” control starts or pauses preview playback. The “Playhead” slider pauses playback and scrubs through the whole play. The readout shows elapsed time and total duration, initially “0:00 / 0:20.” Recorded dialogue plays with its scene. Small sound cues can accompany adding a puppet, changing a light, and starting playback from the beginning when the first scene has no dialogue.
- “On-screen title” is an optional text field for the selected scene. The three light swatches, labelled “Amber light,” “Rose light,” and “Moonlight” for accessibility, change that scene’s lighting.
- “Puppet case” offers “Tiger cub,” “Rabbit,” “Fox,” and “Owl.” Tapping a puppet already in the scene selects its first instance. Tapping one that is absent adds it if there is room. “All puppets” opens the “Puppets” picker.
- “Timeline” is a horizontally scrollable strip of scene thumbnails labelled “Scene 1,” “Scene 2,” and so on, with each scene’s duration. Tapping a thumbnail selects that scene and jumps to its start. “Add scene” inserts a scene after the selection and opens it for editing. It carries forward the duration, scenery, camera, light, and cast, and starts the puppets in the preceding scene’s end poses. Its title and dialogue are empty, and it has no individual story beat.
- The selected scene’s controls appear under its numbered title, with the corresponding story beat or “One shadow” prompt where applicable. “Duration” has stepper controls for 1–60 seconds. “Camera” offers “Wide shot” and “Close-up.” The button labelled with the current scenery, initially “Amber grove,” opens “Scenery.” “Move earlier” and “Move later” shift the scene one place in the timeline. The trash icon labelled “Delete scene” removes the selected scene immediately and selects a remaining scene.
- The “Puppets” editing section has “Add puppet,” which opens the “Puppets” picker. The “Puppet” menu selects an existing cast member and lists entries such as “1. Tiger cub.” The icon labelled “Remove puppet” removes the selected cast member immediately. The “Pose” selector switches between “Start pose” and “End pose.” “Across stage,” “Height,” “Head,” “Left arm,” “Right arm,” and, where available, “Tail” adjust the selected pose. Playback animates between the two poses.
- “Voice” initially shows “Record dialogue” and “Voice is optional.” Tapping “Record dialogue” requests microphone access if needed and starts recording for the selected scene when allowed. While recording, the button reads “Stop recording” and the status reads “Recording this scene…” A take also stops at the scene’s duration. After a successful take, the button reads “Record again” and the status reads “Dialogue recorded. Play the scene to listen.” “Record again” records a replacement. The trash icon labelled “Delete recording” removes the scene’s take.
- “Play name” edits the name shown above the stage and used for future journal entries.
- “Export” renders the full play as a 960 × 540 landscape MP4 with any recorded dialogue. A progress indicator takes the button’s place and is labelled “Exporting movie” for accessibility. On success, the stage returns to the first scene, adds a journal entry, and reveals “Share finished movie” beneath the playback controls. Tapping it opens the iOS share sheet.

### “Puppets” picker

“All puppets” and “Add puppet” open an illustrated grid. Tapping a tile adds that puppet, selects it, and returns to “Stage.” The picker can add another instance of a puppet already onstage when there is room. “Close” dismisses the picker without adding anything. The sheet can also be swiped down.

The tiles are “Tiger cub,” “Rabbit,” “Fox,” “Owl,” “Panda,” “Deer,” “Elephant,” “Crocodile,” “Frog,” “Hedgehog,” “Squirrel,” “Turtle,” “Penguin,” “Crane,” “Koala,” “Monkey,” “Mouse,” “Bat,” “Goat,” “Otter,” “Gecko,” “Moth,” “Seal,” and “Lion cub.”

### “Scenery” picker

Tapping the current scenery opens an illustrated grid. Tapping a tile applies it to the selected scene and returns to “Stage.” “Close” dismisses the picker without changing the scenery. The sheet can also be swiped down.

The tiles are “Amber grove,” “Moon bridge,” “Lantern town,” “Reed pond,” “Cloud stair,” “Salt shore,” “Cave of echoes,” “Firefly garden,” “Snow ridge,” “Paper library,” “Dune arch,” and “Rain roofs.”

### “Stories”

- “Blank play” starts the draft replacement flow for a fresh play with one starter scene.
- The featured card shows “The Lantern Seed,” a preview of its opening scene, and “Stage this story.” The same story also appears in the list. Tapping a story title expands or collapses its three scene prompts. “Stage this story” in the expanded row opens the same draft replacement flow for that story. Confirming loads a named, editable three-scene play with a “Tiger cub,” a second puppet, scenery, an opening title, and the story prompts in the scene editor.
- “One shadow” reads “Tell a scene with one puppet. Try making it speak through movement.” Its three buttons open the draft replacement flow for one-puppet silhouette exercises. Confirming opens “Stage” with the corresponding starting scenery and prompt.

| Exercise button | Starting scenery | Prompt shown in the scene editor |
|---|---|---|
| “Catch a falling leaf” | “Amber grove” | “A leaf floats just out of reach. Show how your puppet tries to catch it.” |
| “Signal from the bridge” | “Moon bridge” | “Someone waits across the bridge. Invent a signal with one puppet.” |
| “Listen for a knock” | “Cave of echoes” | “A knock comes from inside the cave. Show what your puppet hears with a change of pose.” |

The confirmation is titled “Replace the current draft?” and reads “Starting this play replaces the draft on your stage. Your journal entries stay.” “Start a new play” replaces the draft and opens the first scene in “Stage.” “Cancel” keeps the draft and leaves the user in “Stories.”

The 40 U.S. English story titles, in order, are “The Lantern Seed,” “A Bridge for a Whisper,” “The Missing Window,” “The Quietest Splash,” “The Cloud with Pockets,” “Shell Post,” “The Echo That Waited,” “Firefly Rehearsal,” “Footprints in Reverse,” “The Unwritten Page,” “The Walking Arch,” “A Roof for a Raindrop,” “Antlers Full of Autumn,” “The Slow Race,” “The Borrowed Roar,” “Teeth in the Water,” “The Crane's Invisible Kite,” “A Seat for the Sea,” “The Soft Stone,” “The Acorn Audience,” “The Bell under Snow,” “The Bookmark's Holiday,” “Sand That Counts,” “Trading Umbrellas,” “The Tree with Two Shadows,” “The Moon's Reflection Is Late,” “An Empty Parade Float,” “The Lily Pad Map,” “The Frog at the Top Step,” “The Pocket Island,” “A Feather in the Dark,” “The Koala's Night Watch,” “The Smallest Snowball,” “The Shelf Upside Down,” “The Otter's Rain Jar,” “The Folded Storm,” “The Gecko's Quiet Shoes,” “The Bridge Has Hiccups,” “A Line around the Square,” and “The Seal's Floating Stage.”

### “Journal”

The screen heading is “Creative journal.” It shows three technique cards, “First dialogue,” “Change of shot,” and “Finished play,” with accessibility states “Locked” and “Earned.” “First dialogue” can be earned by successfully recording dialogue, “Change of shot” by changing a scene’s camera, and “Finished play” by successfully exporting a movie.

Before the first export, the screen reads “Export a play to add it to your journal.” Each successful export adds a row, newest first, showing the play name or “Untitled play,” the date, the duration, and the techniques demonstrated. “Finished play” appears on every entry. “First dialogue” marks an export with dialogue, “Change of shot” marks a play using both camera framings, “One shadow” marks an exercise with exactly one puppet in every scene, “Joint movement” marks a change in a head, arm, or tail angle between poses, and “On-screen titles” marks a play with at least one nonblank scene title. The cards and entries are read-only.

## Features

- “Stage,” “Timeline,” and “Add scene” for building plays with up to 12 scenes, reordering them, and setting each scene’s duration.
- “Puppet case,” “All puppets,” and “Add puppet” for casting from 24 animal puppets.
- “Start pose” and “End pose” for animating position, head, arms, and supported tails, with onstage dragging and sliders.
- “Scenery,” “Amber light,” “Rose light,” “Moonlight,” “Wide shot,” “Close-up,” and “On-screen title” for composing each scene.
- “Play,” “Pause,” and “Playhead” for previewing and scrubbing the play.
- “Record dialogue,” “Record again,” and “Delete recording” for optional spoken dialogue per scene.
- “Blank play,” 40 built-in “Stories,” and three “One shadow” exercises as starting points.
- “Export” and “Share finished movie” for making and sharing MP4 movies.
- “Creative journal” for a dated record of exports and technique milestones.
- Automatic resume of the current draft and its recorded dialogue.

## Behaviours that can look like bugs

- “Back” is hidden on the first introduction page. Use “Next,” a page indicator, or “Skip.” The introduction is a preview of the tools. It has no posing or lighting task to complete before entering.
- “Blank play,” “Stage this story,” and the “One shadow” exercises always ask “Replace the current draft?” even on a fresh install. Tap “Start a new play” to proceed or “Cancel” to keep the draft. There is one editable draft at a time.
- “All puppets” and “Add puppet” disable at four puppets per scene, or one in “One shadow.” At capacity, “Puppet case” still selects puppets already onstage. Use “Remove puppet” to make room. Removing the last puppet hides “Pose” and its sliders until a puppet is added. “Tail” is unavailable for “Frog,” “Hedgehog,” “Koala,” “Bat,” and “Moth.”
- “Add scene” disables at 12 scenes. “Delete scene” disables when only one remains. “Move earlier” disables on the first scene and “Move later” disables on the last. Delete another scene to free a slot or choose a scene that can move in the desired direction.
- The “Playhead” can show a different scene from the one selected in “Timeline.” Position handles are available when playback is paused and the preview shows the selected scene. Tap its timeline thumbnail to return to its start, or choose “Start pose” or “End pose” to jump to the pose being edited. Playback stops at the end. Tapping “Play” again starts from the beginning.
- Editing, playback, and tab switching are temporarily disabled during the microphone permission request, recording, and export. Respond to the permission prompt, tap “Stop recording,” or wait for the take or export to finish. Leaving the app’s active screen pauses preview playback and stops recording.
- “Share finished movie” appears after a successful “Export.” It shares the last successful render in the current session, so export again to include later edits. The control clears when a new play replaces the draft or the app cold-launches. “Creative journal” grows by one row on every successful export, including repeated exports of the same play. Its rows cannot reopen drafts or share movies.
- Alerts are titled “Tig Rapaw.” “The saved draft could not be opened.” means the studio opens with a starter draft. “The studio could not save your changes.” reports a save failure. “The dialogue could not be recorded.” and “The movie could not be exported. Your draft is saved.” can be dismissed with “OK” before retrying. The microphone denial alert reads “Microphone access is off. You can still edit, preview and export your play.” It offers “OK” and “Open Settings.” Enable microphone access in iOS Settings to record, or dismiss it and continue without dialogue.

## Starter content and resume

The first draft and “Blank play” both start with one 20-second scene, a “Tiger cub” with preset start and end poses, “Amber grove,” “Amber light,” and “Wide shot.” The name, on-screen title, and dialogue start empty. The “Creative journal” starts empty and its technique cards are locked.

“Stories” includes 40 ready-to-stage stories with three prompts and three editable scenes each. The featured “The Lantern Seed” opens with “Tiger cub” and “Rabbit,” with “Amber grove,” “Moon bridge,” and “Amber grove” as its three sets. Its U.S. English prompts are “A rabbit finds a warm seed under the tiger cub's lantern.”, “When they plant it, a spot of light rolls away between the trees.”, and “The light stops at two empty lanterns. Which one should they open?” The three “One shadow” exercises each start with one scene and one puppet.

The current play, its recorded dialogue, journal entries, and earned techniques save automatically on the device. A cold launch resumes the draft in “Stage” at the first scene and start pose. Confirming a new play replaces the previous editable draft. Journal entries and earned techniques carry over.

## Permissions

The microphone is the only permission requested. The iOS prompt appears when the user first taps “Record dialogue” and permission is undecided. The exact U.S., British, Canadian, and Australian English usage description is “Record dialogue for your shadow play.”

| Language | Exact usage description |
|---|---|
| French, France and Canada | “Enregistre des dialogues pour ton théâtre d’ombres.” |
| German | “Nimm Dialoge für dein Schattenspiel auf.” |
| Italian | “Registra i dialoghi per il tuo teatro delle ombre.” |
| Dutch | “Neem dialogen op voor je schaduwspel.” |
| Japanese | “影絵のせりふを録音します。” |
| Korean | “그림자 공연에 쓸 대사를 녹음해요.” |
| Swedish | “Spela in dialog till ditt skuggspel.” |
| Danish | “Optag dialog til dit skyggespil.” |
| Norwegian Bokmål | “Ta opp dialog til skyggespillet ditt.” |
| Finnish | “Äänitä vuoropuhelua varjonäytelmääsi.” |
| Arabic | “سجّل الحوار لمسرحية الظلال.” |
| Traditional Chinese | “為你的影子戲錄下對話。” |
| Brazilian Portuguese | “Grave os diálogos da sua peça de sombras.” |

## Absent

- Login or accounts, in-app purchase, ads, analytics, account deletion flow, and App Tracking Transparency prompt are absent.
- User-generated content is present as locally created plays, names, on-screen titles, dialogue, and movies. There is no in-app public feed, publishing destination, or community.

## Data and support

Drafts, dialogue recordings, earned techniques, and journal entries stay on the device. Editing, preview, recording, and export work offline. “Share finished movie” hands the exported movie to the destination the user chooses in the iOS share sheet. There is no in-app account sync, “Contact” or “Support” control, or settings screen. “Open Settings” in the microphone alert opens the app’s system settings.

## Scanning and health

None.

## Platform

- iPhone and iPad, with a minimum of iOS 17.0. iPhone supports portrait and both landscape orientations. iPad also supports upside-down portrait. In wider layouts, “Stage” places the preview and timeline beside the scene controls.
- The same creative tools and starter options are available across regions. The app follows the system’s app-language selection and preferred languages, falling back to U.S. English. Dates and numbers follow system formatting. There is no in-app language or region selector.
- Supported localizations are English for the U.S., U.K., Canada, and Australia, French for France and Canada, German, Italian, Dutch, Japanese, Korean, Swedish, Danish, Norwegian Bokmål, Finnish, Arabic for Saudi Arabia, Traditional Chinese, and Brazilian Portuguese. Canadian and Australian English use the British English interface. Canadian English uses U.S. English story text, and Canadian French uses the French interface and stories. Arabic supports right-to-left onboarding navigation.

## Category

Entertainment.
