# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

## [1.1.0] - 2026-12-06

### Deprecated

- Agent Scheduler is deprecated, and this is its last release. Scheduled tasks in the Claude desktop app replace it. The readme explains how to move your tasks.

### Added

- Every: run a task every 5, 10, 15 or 30 minutes, or every 1, 2 or 4 hours.
- Only when: a condition a quick model checks before an Every task runs, so quiet checks cost little and leave no run behind.

### Fixed

- A running task keeps the Mac awake, so a long run no longer stops when the Mac goes to sleep.

## [1.0.2] - 2026-11-03

### Changed

- Tasks run on Claude Opus 5.5 instead of Claude Code's default model.

## [1.0.1] - 2026-11-03

### Fixed

- Re-add no longer crashes on a server with custom headers, and leaves servers with their own OAuth settings alone.
- A server whose tools fail to load shows as not connecting instead of Connected, and error text no longer changes a server's status.
- centralOS connected through claude.ai counts as your centralOS connection.
- A task whose instructions are only spaces or blank lines no longer runs.
- A task that finishes within a few seconds still sends its notification.

## [1.0.0] - 2026-11-03

### Added

- A menu bar app for scheduling centralOS agent tasks that run through Claude Code on this Mac.
- Tasks with a name, instructions, a working folder and a schedule: Off, Daily, Weekly on chosen days, or Monthly on the 1st to 28th, with a 24-hour time picker.
- Tasks run under launchd, so they keep running when the app is closed and catch up after sleep.
- A launch page for connecting centralOS and Claude, with optional notifications and open at login.
- The centralOS MCP status in the menu, with Connect, Sign in and Re-add.
- Run now, Last run (resumes the session in Terminal) and Check tools on each task.
- Pause and Resume for all schedules.
- Silent notifications with each task's result.
- A saved change to a running task waits until that run finishes.
- Signed with Developer ID and notarized by Apple.
