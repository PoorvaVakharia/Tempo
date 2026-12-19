# Tempo · Project report

## Why the interval changes

The original conditioning project asked whether a brief self-check could help someone return to a task without interrupting them as often when work was going well. Tempo preserves the decision that made that experiment personal. The person doing the work decides whether they were focused.

The PowerShell listing in *Dynamic timer that adjusts based on your focus* is the reference implementation. Start at 300 seconds. For each answer, compute the next duration from the current duration in whole seconds.

| Answer | Calculation | Starting at 05:00 |
|---|---|---|
| Yes | Round 1.25 × seconds up | 06:15 |
| No | Round 0.75 × seconds up, with a floor of 60 | 03:45 |

Rounding matters. Three Yes answers produce 06:15, 07:49 and 09:47. A No then gives 07:21. A Yes followed by a No does not cancel out. Before rounding, that pair retains 93.75% of the starting interval. Alternating answers can drive the timer downward even if the share of Yes answers stays constant.

## What the records show

The personal workbook's **Cummulative** sheet, cells B4 through B238, contains 235 numeric values in minutes. The summary uses all of them without interpolating missing trials or reconstructing answers.

| Measure | Result |
|---|---:|
| Median scheduled interval | 1 min 34 sec |
| Mean scheduled interval | 2 min 58 sec |
| Longest recorded interval | about 23 min 55 sec |
| At the one-minute floor | 74 of 235 (31.5%) |
| At least 15 minutes | 4 of 235 (1.7%) |

The opening sequence matches the script. Some later values contain fractional seconds when converted from minutes. The comparison workbook, *Psychology Conditioning Project Data*, also includes restarted check numbers. Pooling the two series could mix different sessions and methods. The comparison series was therefore excluded from the table.

*ADHD Personal Project* and *AHBH Conditioning Experiment Project* describe the intended conditioning effect. *Copy of ADHD Project - MAIN* provides day and subject context. The recorded interval is a timer setting. It cannot establish how long someone concentrated, whether they completed a task, or whether the intervention caused improvement. The original files remain outside this repository.

## When the camera helps

Fifteen minutes is a conservative design choice. In the personal series it would have made very few intervals eligible. People who want earlier assistance can lower the threshold. Eligibility uses the scheduled duration from the start of an interval.

Apple Vision supplies a pretrained face detector. No model is trained on the project records. They do not pair video with independently verified attention labels. The app uses an observable event, sustained disappearance after a face was visible. A gap of over five seconds between samples breaks the absence streak.

For example, eight minutes into a 20-minute interval, the absence rule could reduce the scheduled total to 15 minutes. Seven minutes would remain. The camera then stops for that interval. At the check, a Yes schedules 18:45 and a No schedules 11:15. History distinguishes the automatic change from the person's answer. Someone looking down to write could trigger this behavior unintentionally.

## Verification and release plan

Automated tests compare both branches with the rounding formula for every whole second from 60 through 100,000. They also exercise the opening sequence, initial absence, sustained absence, interrupted samples, pause, resume, duplicate answers, reset and local history reload. The native window was rendered for visual inspection. The Apple silicon build was locally signed and verified.

Before public distribution, test the following on real hardware.

- Let a full interval expire while another app is active, while minimized and across sleep. Verify the check waits for a response.
- Deny camera access. Confirm that manual timing continues. Allow it, set five minutes, establish face presence and move out of frame. Confirm a single reduction to 03:45 and check that capture stops.
- Try paper reading, low light, different camera positions and another person entering the frame. Record unwanted changes without collecting images.
- Review keyboard navigation, VoiceOver announcements, contrast and interruption burden with volunteers. Sign and notarize public binaries with an Apple Developer identity.

A useful next study would alternate manual and camera-assisted sessions in randomized order for each consenting participant. Compare completed planned tasks, unwanted prompts per hour and self-rated interruption burden. Collect corrections to automatic decisions separately. A longer interval alone should never define success.

## Early check-ins

Check in now uses elapsed active time based on the displayed countdown. Both choices retain hundredths of a second and have a one-minute floor. Scheduled checks still round up to whole seconds.
