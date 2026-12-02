# Tig Rapaw quality report

## Stage and introduction

The editor uses an amber-lit scrim with curtains, hinged silhouettes on rods, a puppet case, and a filmstrip. Moving a puppet, editing a title, and changing the light update the stage. The story library contains 40 open-ended plays with three scenes each. The editor has 24 puppets and 12 sets. The journal keeps each finished play’s running time and techniques. The library includes a one-shadow exercise and the journal tracks the dialogue, framing, and finished-play badges.

On iPhone 18 Pro and iPad Pro 13-inch, the test skipped the introduction, reopened the app, staged *The Lantern Seed*, denied microphone access, edited the title, added and moved a puppet, changed the lighting in two shots, exported the play, and reopened the journal. Both device runs captured the editor, export result, and journal. Both device runs also opened the German and Japanese libraries and checked the US English fallback with Spanish (Mexico) preferences.

The iPhone introduction recording captures a forward drag, a slow reverse drag with intermediate shapes and colors, and the final handoff to the working stage. The first-launch test also checked the button route and that the introduction stays dismissed after reopening. The artwork respects the system Reduce Motion setting. The simulator run did not exercise that setting separately.

## Bundled languages and product name

The built app passed locale negotiation and fallback tests for all 15 Tier‑1 locales plus ar-SA, zh-Hant, and pt-BR. Every locale resolves to 130 interface strings and 40 stable story IDs, with 120 prompts. The non-English catalogs have zero prompts identical to the English original. A sample of story scenes was reviewed for meaning across the catalogs. The audit lists any identical interface labels reviewed as conventional words or the product name. English (United States) is the default. English and French variants share resources where the wording agrees.

The native launch screen and the base and localized bundle names spell **Tig Rapaw**. The introduction, stage, native microphone prompt, and exported filename `Tig Rapaw.mp4` use that spelling. A separate iPad test passed and captured the same spelling in the Settings app list and on the app’s Settings page. The app has no separate watch app, widget, or notification surface. In the first end-to-end runs, tapping Open Settings in the microphone alert reached general Settings on both simulators. Those runs completed the theatre workflow before the Settings assertion failed.

## Video, audio, and limits

Both exported files run for 60 seconds. The tests compared decoded movie frames with the shared stage renderer and checked the title area against an untitled frame. The voiced example uses an original, locally generated speech fixture. The test verified audio signal in the second scene. A live microphone take on physical hardware is still unverified. Three original sound cues mark puppet pickup, a lighting change, and the start of playback. They are muted in simulator QA.

Export uses on-device rendering and local media. The simulator runtime could not load the process sandbox library required to prove a network-disconnected run. The separate network-isolation check was skipped. No physical device was used.

## Evidence

- [iPhone and iPad overview](overview.png)
- [First captured iPhone home with a saved play](iphone-en-US-home-before.png)
- [Two-way introduction and stage handoff](iphone-onboarding-morph.mp4)
- [Editing and export on iPhone](iphone-edit-and-export.mp4)
- [60-second export with spoken dialogue](the-lantern-seed-with-dialogue.mp4)
- [Preview at 25 seconds](preview-at-25-seconds.png) and [the decoded video frame](export-at-25-seconds.png)
- [German library](iphone-de-DE-stories.png), [Japanese library](iphone-ja-JP-stories.png), and [bundle audit](bundle-name-audit.json)
- [Native launch screen](iphone-launch.png), [microphone prompt](iphone-microphone-permission.png), and [app Settings on iPad](ipad-system-app-settings.png)
