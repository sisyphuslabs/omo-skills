# AGENTS.md

- The command is one POSIX `sh` script: `skills/omo-skills/scripts/omo-skills`. Keep it free of bash-only syntax and of dependencies beyond git and coreutils present on macOS and Linux.
- Never copy omo's skills or memory into this repo. Everything is resolved from the installed omo at call time.
- The memory repo is read-only from here. No command may write to it.
- Before a commit: `sh tests/smoke.sh` and `shellcheck -s sh skills/omo-skills/scripts/omo-skills install.sh tests/smoke.sh` both pass.
