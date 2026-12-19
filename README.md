# Tempo

A native Mac timer for people who want a little help returning to a task. Start with five minutes. Answer one question when the ring runs out. Let the next check come a little sooner or later.

![Tempo at the start of a five-minute interval](Preview.png)

## Try it

Open Tempo.app on macOS 14 or later. The supplied build is for Apple silicon and is locally signed. For a Mac that blocks the unnotarized download, build from source with Apple's Command Line Tools or Xcode installed.

```sh
./test.sh
./build.sh
open build/Tempo.app
```

1. Choose **Edit**, enter a task and press **Done** or Return. Starting the timer also saves your edit. Choose **Pause** to change tasks while working. The next check uses the new name. Leave the window open. You can minimize it while you work.
2. At the check, choose **Yes** or **No**. Each button previews the next interval. The timer waits for your answer and starts again immediately afterward.
3. Use **Check in now** for an adjustment based on the scheduled length minus the displayed remaining time. Paused time is excluded. With 03:15 left of 05:00, No gives 01:18.75 and Yes gives 02:11.25. Both keep the one-minute minimum. **Pause** keeps your remaining seconds. **Reset timer** returns to five minutes and keeps history.
4. Turn on **Chime** for an audible cue. The check brings Tempo forward, so save it for work where interruptions are welcome.

## Focus trend

![Example color-coded check intervals](Trend.png)

Graphs and Export opens on a color-coded dot plot. Focus Check # counts answers in the selection. Focus Time (minutes) is the next scheduled interval, so a Yes at five minutes plots 6.25. Camera changes are excluded. Filter by assignment and inclusive local dates, hover for details or enable Connect dots to join consecutive checks for the same assignment. CSV always includes all retained data.

## Assignment totals and CSV

Recent checks shows cumulative running time by assignment in hours, minutes and seconds. Scroll for more assignments. Using the same name continues its total. A blank name groups time under Unassigned. Pausing, waiting for an answer and idle time add nothing. Reset retains elapsed work. Clear removes both time and check history.

Open **Graphs and Export** to compare assignments by active time or by answers. Choose **Export CSV** to save all available data, including the active interval so far. Only the latest 50 checks appear in the sidebar. Checks saved by older versions are available in the export but have no measured work segments.

![Example of assignment totals using sample data](Graphs.png)

In a spreadsheet, group by assignment and sum active_seconds. Only Active rows contribute seconds. Focused and Refocus rows describe self-reports, and Camera rows describe automatic adjustments. Timestamps are UTC. A work segment begins on start or resume and ends on pause, reset or check. A snapshot during a running interval includes time up to export. Each export is cumulative. Avoid combining overlapping snapshots. Names starting with spreadsheet formula symbols get a protective apostrophe.

## Optional camera assist

Off by default. Choose a threshold from 5 to 30 minutes. When a scheduled interval meets it, Apple Vision samples face presence about every two seconds. After seeing a face, 30 seconds of continuous absence applies the same decrease as No once to the current interval. Elapsed time is credited. A check appears immediately if the new deadline has passed. A face never triggers Yes.

For reading on paper, working with other people, or moving around, try manual mode first. Another face can keep the detector active. Poor lighting can cause an unwanted adjustment. Pause stops capture and clears the absence counter. Camera failures leave manual checks available.

## Privacy

No account, network calls, analytics, saved video, face templates or training uploads. The app keeps timestamped work segments, interval changes and their reasons in local preferences. **Clear** removes that history. Tempo remembers the current task locally across restarts. Each check keeps its own task name. To remove saved names, clear history and save a blank task with Edit. Camera permission is controlled by macOS.

## Development

SwiftUI handles the window. ClockModel owns transitions and timing. Rule contains the arithmetic and presence logic. Camera serializes AVFoundation capture and Vision requests. No package downloads are required. The scripts use the installed macOS 15.4 SDK when available unless SDKROOT is set.

Run both scripts before submitting a change. Include regression tests for timing changes and use synthetic examples in issues. Please keep personal records and camera images out of contributions.

Read the [project report](REPORT.md) for the original experiment, design decisions and release checklist. Tempo is an experimental productivity tool. Its effectiveness for ADHD has not been established.
