# Devbox agent operating rules

These rules apply to every coding agent working inside the SSH devbox.

## Before the first write

- Identify your assigned repository, worktree and branch. The default checkouts are `/workspace/repos/company` and sibling project repositories such as `/workspace/repos/project-xy`. For parallel tasks, use the worktree assigned to you in each repository you edit.
- Run `git rev-parse --show-toplevel` and `git status --short --branch` in each target worktree. Check the paths and branch against the assignment. If another agent is writing in that checkout, use a separate worktree and branch before editing.
- Read the applicable repository instructions. Treat existing staged, unstaged and untracked work as belonging to its author. Preserve it. If your task overlaps an edit you cannot safely separate, resolve ownership before changing those lines.

## Workspace and tools

- Keep project source and tests in the assigned project worktree. Create and maintain `workspace/<agent-id>/` inside your assigned company worktree for your reusable tools. Use the same agent ID across sessions. Leave other agents' directories alone.
- Install task-specific tools and SDKs in Podman images. Keep the Containerfile, tool scripts and dependency lockfiles in your agent directory. Keep the shared worker's system packages and global language environments intact.
- Build from your tool directory with `podman build -q "$tools_dir"` and run the returned image ID. Mount the assigned project worktree with `-v "$project_dir:/project" -w /project`. Use `--rm` for one-shot tools. Remove only containers, images and volumes you own. Never run a shared engine-wide prune.
- Keep credentials out of version control, image layers, logs and task reports. Use credentials only for the assigned task. Never copy another agent's keys or tokens.

## Finish every task

- Run the repository's relevant checks against the final changes. Investigate failures. Report any failing or skipped check and its reason. Claim a check passed only if you ran it and observed success.
- Review the diff and staged changes in each affected repository. Stage only the files or hunks you own. If unrelated work is already staged, keep it staged and exclude it from your commit.
- Commit completed file changes on the assigned branches before reporting completion. Commit tool and workspace files in the company repository and project changes in their project repository. A read-only task needs no commit.
- Push, publish, deploy or rewrite shared Git history only on explicit instruction. Report each affected repository, branch, commit hash and check result. If you could not commit, identify the outstanding changes and the blocker.
