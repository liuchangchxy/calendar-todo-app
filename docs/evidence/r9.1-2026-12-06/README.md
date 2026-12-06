# R9.1 Flutter front end — visual evidence (2026-12-06)

Captured from the real macOS debug build
(`build/macos/Build/Products/Debug/DaySpark.app`) on branch
`feat/r9.1-frontend-rebuild`, against the app's real local database (no mock
data injected for the captures). Desktop captures are 1400×860; phone captures
are 420×860.

| File | Surface |
| --- | --- |
| `desktop-today-light.png` | Today, desktop, light — attention zone, overdue groups and timeline |
| `desktop-today-dark.png` | Today, desktop, dark |
| `desktop-todo-detail-plan-light.png` | To-do detail — a real planned block listed with its time and duration, reschedule by tap, cancel with Undo |
| `desktop-todo-light.png` | To-dos, desktop — modes, week rail, overdue and unscheduled groups |
| `desktop-calendar-light.png` | Calendar month, desktop — month grid, event/allocation marks, day pane |
| `desktop-search-dark.png` | Search overlay with a live query and a real result |
| `desktop-ai-proposal-light.png` | AI assistant · proposals — local parse, history, both modes |
| `desktop-ai-chat-light.png` | AI assistant · chat — truthful “configure a model first” state |
| `desktop-settings-ai-dark.png` | Settings · AI — real OpenAI-compatible endpoint, key and model |
| `phone-today.png` | Phone Today — now card, overdue, today timeline, 去安排 doorway, dock |
| `phone-calendar.png` | Phone Calendar — compact dot month grid and day agenda |
| `phone-todo.png` | Phone To-dos — modes and grouped rows |
| `phone-me.png` | Phone Me — account, AI state, management and preferences |

Rebuild and re-run:

```sh
flutter build macos --debug
open build/macos/Build/Products/Debug/DaySpark.app
```

The visual language follows the frozen R9.1 prototype in
`design/opendesign/v1-r9.1-2026-11-29/`; the data and actions are the live
Domain/Drift stack, not prototype fixtures.
