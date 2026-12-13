# Maintaining the image catalogue and restore benchmarks

- The development image is in `.devcontainer/`. General R and Bioconductor builds live in `images/`. Keep plain R available and use the matching official Bioconductor base for new Bioconductor builds. Check the actual R patch, release, architecture and provider indexes before naming a tag.
- Share general image layers. Keep SATVI providers optional and replaceable through the single project configuration in `images/profile.md`. Delegate package selection to renvvv and check the installed Feature before relying on a command.
- Keep project locks and historical Git revisions intact. Use exact mode for archival comparisons. Check installed versions and namespace loading alongside failures, deviations, cache hits and compilation counts. Never treat a partial library as a reproduced analysis.
- For image changes use the relevant smoke or catalogue workflow. For startup changes see `benchmark/README.md` and compare cold, retained and disconnected runs with the same inputs. Report the image digest, lock checksum, tool versions, elapsed time and incremental storage.
- Follow `cytometry/README.md` for FlowJo validation, including thread settings and population comparisons. Keep patient data and private credentials out of fixtures and logs. Separate measured platforms from proposed support.

## Coding and review

For coding and code review, read `.agents/skills/ponytail/SKILL.md` and use full mode by default. Use ultra only when explicitly requested. Repository-specific requirements for correctness, reproducibility, security and validation take precedence.

## Engineering principles

Optimise for operational simplicity, reliability, reproducibility and
recoverability. Assume capable coding agents will maintain the
implementation. Additional implementation complexity is acceptable when
it demonstrably improves these properties or reduces human intervention.
Prefer the simplest design that achieves those outcomes. Avoid unnecessary
coupling, dependencies and failure modes. Preserve deliberate safeguards
unless they are redundant, obsolete or better addressed by a simpler design.

Keep scientific assumptions, statistical methods, data transformations
and analytical decisions transparent, independently testable and
understandable to human researchers.
