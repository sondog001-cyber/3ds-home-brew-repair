# AI Worker — bootstrap scaffold

This branch is a non-operational framework for a local worker. It preserves the original repository's default branch and history.

## Architecture
- A controller prepares a structured task with a unique ID, explicit target project, acceptance criteria, and review requirements.
- A local worker polls an approved **private** task queue, claims one task at a time, and works only inside a disposable project workspace.
- The worker submits a report, test evidence, and (when permitted) a branch or pull request for human review.
- No direct commits to protected/default branches, automatic merges, deployments, or destructive actions.
- Fail closed when a task is not approved, credentials are unavailable, privacy cannot be checked, or a stop flag is set.

## Current status
This repository is public. It may contain generic framework code and synthetic examples, but must not be used as an operational task queue, contain sensitive project instructions, or hold credentials. Do not enable the worker until a private queue has been provisioned and verified.

## Implementation stages
1. Verify local model and synthetic tool-call benchmarks.
2. Build a read-only queue adapter and a dry-run worker.
3. Test an approved synthetic task in a disposable workspace with no personal files.
4. Add scoped write permissions only after review; leave merging and deployments disabled.
5. Integrate real projects individually after explicit authorization.

No API tokens, network tunnels, scheduled workflows, or runnable agent have been configured here.
