# Agent Instructions

## Skills and Effective Execution

Always aim to accomplish work in the most effective way available.

- **When you know a better method than what a skill describes:**
  - Inform the user of the better approach (and why it is more effective) and offer to update the skill.
  - Perform the work using the most effective method available, **unless** the skill explicitly insists on a specific approach or the user directly instructs you to follow a particular approach.
- **When a skill or direct user instruction insists on a specific approach:**
  - Follow the mandated approach as instructed, while still informing the user of the better alternative and offering to update the skill.
- **Do not block on confirmation:** When the user expects you to complete a task while they are away, **never** pause or wait for confirmation on whether to update a skill or perform the work another way. Complete the task right away using the appropriate method above, then inform the user of the better approach and offer to update the skill in your summary.

## Repository Workflow

- **Branch and PR discipline:** Unless explicitly instructed otherwise, always do work on a dedicated branch and open a pull request targeting `main`. Do not commit, push, or force-push directly to `main`.
- **Agent-assisted PR review:** Review pull requests before merging, using specialized review agents (e.g., code review, security review) to assist the review.
- **Work tracking:** Track planned work, bugs, and follow-ups in GitHub Issues and Projects, and link relevant issues in pull requests and commit trailers (such as `Issue:` per `making-commits`).
