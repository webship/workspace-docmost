# Changelog

## 1.0.0 (2026-12-22)

- First release: the Docmost builder (`cmd-docmost-project.sh`: the open-source wiki from its official image 0.98.2,
  the community edition with no licence key and telemetry off, with PostgreSQL and Redis, each container capped at
  1 GB; `--add-users` the workspace and the accounts administrator and member, `--install` the test content of the
  step pack), the CLI tool (`cmd-tools-docmost-cli.sh`: status, `--sql`, `--restart`, `--logs`, `--counts`, the
  default accounts), the step pack `@webship-js/docmost-steps` wired into the testing setup, and the AI items (two
  agents, a skill, a command, two prompts).
