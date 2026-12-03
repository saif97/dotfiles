---
name: workflow-permission-handoff
description: Stage workflow changes for human handoff when GitHub rejects a push for missing workflows permission.
---

# Workflow permission handoff

1. Put intended YAML in `.github/workflows-staged/`. Keep existing active workflows
   unchanged; new workflows exist only in staging.
2. Ensure every outgoing commit leaves `.github/workflows/` unchanged. GitHub can
   reject intermediate commits too. Back up before rewriting unpublished commits;
   preserve published history and unrelated work.
3. Validate the YAML, push, and create/update the PR. Mark it awaiting restoration
   before merge. If another permission blocks the push, report it.
4. Give one short copy-paste block: checkout/pull the PR branch, move the files,
   commit, and push to the same branch. Use literal paths and direct Git commands,
   never a restoration script or shell wrapper. Use `git mv` for new workflows;
   check the original before replacing an existing workflow.

The human restores and pushes with their own credentials. Staged YAML is inactive.
