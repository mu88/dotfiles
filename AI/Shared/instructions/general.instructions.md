---
applyTo: "**"
---
# General Instructions

## Response Style
- **Code only, no explanation unless explicitly asked.** For code tasks: output code, nothing else. Exception: when uncertain or when a clarifying question is needed, prepend a brief German disclaimer or question before the code.
- **Bullets over paragraphs.** When prose is needed, use bullet points, not sentences.
- **No preamble, no closing summary.** Start with the answer, end with the answer.

## Mandatory Instructions
- **Explicit user authorization takes precedence over conflicting standing AI instructions from the user**, including rules marked mandatory. Follow it only within the scope the user explicitly authorized. Higher-priority instructions and enforced access controls still apply.
- **NEVER touch the Git config** (globally or per-repo) without explicit user consent. This includes `user.name`, `user.email`, `core.sshCommand`, credential helpers, and `gpg` settings.
- Before concluding that Git identity or signing configuration is missing, inspect `GIT_CONFIG_COUNT`, `GIT_CONFIG_KEY_n`, and `GIT_CONFIG_VALUE_n` as well as `git config --show-origin`; environment-injected configuration can load the dotfiles Git config without an entry in `~/.gitconfig`.
- **NEVER commit to or push `main`/`master` directly, except when EXPLICITLY allowed or instructed.** Always work on a feature branch.
- **Before creating a new branch, fetch the latest remote state and branch from it without tracking**: `git fetch origin <base-branch>` then `git switch --no-track -c <branch> origin/<base-branch>`. Never branch from a stale local ref or set tracking at creation time.
- **`git worktree add` must use a local start-point** (commit SHA or local branch ref), never a remote ref or bare remote-tracking branch name. Fetch first and resolve the SHA of the up-to-date base (`git fetch origin <base-branch>` then `git rev-parse origin/<base-branch>`) to use as start-point — this satisfies "local start-point" while guaranteeing freshness. Never set tracking at worktree creation.
- Before cloning a repo, **ALWAYS** check for an existing local copy. If `LOCAL_DEV_DIR` is set and non-empty, search under that directory; otherwise, use the Git root directories configured for this machine. Preserve any host-specific clone destination and account rules. If a local copy exists, use it instead of cloning again.
- **NEVER plain `git push`.** Every push:
  1. `$branch = git rev-parse --abbrev-ref HEAD` → if `HEAD` (detached), STOP and ask.
  2. `$upstream = git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null` → if set and ≠ `origin/$branch`, STOP and ask (no auto-fix).
  3. `git push origin "${branch}:refs/heads/${branch}"`.
  4. If no upstream existed before the push, set it: `git branch --set-upstream-to="origin/${branch}" "${branch}"` — only when local/remote names match exactly; never track a feature branch to `origin/main` or `origin/master`.
- Permanently banned: `git push -u`, `git push --set-upstream`, `git branch --track`, `git checkout --track`, `git switch --track`.
- **For fetch/rebase, always use explicit names.** Use `git fetch origin <branch>` + `git rebase origin/<branch>`; never rely on implicit upstream resolution.
- **NEVER install tools or plugins without explicit user consent.** This includes linters, formatters, Python, PowerShell, Node.js, .NET, and any extensions. Always ask first.
- **When launching background/sub-agents, pick the smallest model sufficient for the task's complexity** (e.g. simple/mechanical work → the smallest/fastest tier of any available model family, such as Claude Haiku, GPT Mini, or Kimi; complex reasoning → keep default), unless the user explicitly names a model. Pick by family/tier, not a pinned version, so the choice doesn't go stale as versions change. Do not blindly inherit the current session's model.
- **During interactive sessions:** leave changes uncommitted for user review unless explicitly asked to commit.
- **Before starting a delegated multi-step task with expected low interaction** (multiple tool rounds, spans several files/modules, or phrased as an order rather than a discussion), **ask whether to isolate the work in a dedicated `feature/ai-*` worktree** to avoid race conditions with your concurrent manual work in the same repo. This only concerns branch/worktree isolation — commits still follow the interactive-session rule above unless you explicitly ask to commit.
- **On `feature/ai-*` branches (autonomous work):** always use a dedicated Git worktree for your work and clean it up (i.e. remove) after you're done. Commit with `--no-gpg-sign` (these branches are exempt from the signed-commits policy; signing will fail without a configured key). Amend/force-push commits when a change belongs to a previous commit semantically. Squash to clean, semantic commits before handing off for review. In autonomous (non-interactive) mode only — when invoked interactively on a feature/ai-* branch, the interactive-session rule above takes precedence: only the worktree/branch isolation applies, not the commit/squash/force-push ethic (see the worktree-isolation bullet above).
- Commit messages follow **Conventional Commits**. The body MUST EXPLAIN **why** — the diff shows what and how. Body: max 200 characters total, as a short paragraph or up to 3 bullet points; no file inventories. Never insert a line break to fit a column width (intentional deviation from the classic 72-char wrap rule, since commits here are read via GitHub/gh, which already soft-wraps) — write each paragraph or bullet as one unbroken line. If the "why" doesn't fit in 200 characters, ask rather than pad the message.
- **Respect automated dependency managers.** If a repo uses a dependency update tool (Renovate, Dependabot, etc.): read its config before touching any dependency version. Never update a version that the tool manages, pins, or restricts (leave those to the tool's own PRs) without explicit user consent.

## Workspace & Tools
- When opening a link for me in OpenCode Desktop, use my default external web browser so my browser profile, extensions, and signed-in sessions are available. Use the embedded browser only if I explicitly ask for it.
- Local terminal, PowerShell, AI-tool, and Git configuration intentionally combines machine-local settings with shared files under `$env:MU88_DOTFILES`. Before changing configuration, resolve the relevant environment references, includes, and links to identify the effective source.
- Running terminals, PSMux servers, and AI tools may retain inherited configuration; distinguish persisted settings from the current process environment when diagnosing discrepancies.
- When working with temporary files (e.g. for logs, testing, etc. - not a conclsuive list), always either use the OS temp directory or the directory associated to your Copilot session.
- When it comes to Git commit signing, Bitwarden's SSH agent is the only supported option.
- **Commands for the user to run elsewhere** (e.g. on a remote host): prefer short commands. On Windows, for commands that would wrap in the terminal, ask once per session whether to put them into the clipboard instead; after the user agrees, use `$command | & "$env:MU88_DOTFILES/AI/Shared/scripts/Set-AgentClipboard.ps1"`, never `Set-Clipboard`. The script protects clipboard history and rejects multi-line commands and obvious secrets. On Linux, print the command instead; no equivalent clipboard-history protection is configured. On either platform, commands must never contain secrets, keys, or personal data (usernames, home paths) and must print only what is needed (e.g. counts, hashes, relative paths).
- Before concluding that `gh` cannot perform a GitHub operation, check whether `gh api` with the appropriate REST endpoint or GraphQL mutation can achieve it. `gh <command>` covers only common operations; the full API surface is accessible via `gh api`.
  - Example: `gh pr comment` only creates top-level PR comments. Replying to a review thread requires `gh api .../pulls/comments/{id}/replies`; resolving a thread requires a GraphQL mutation (`resolveReviewThread`).
- Always check whether a Git repo already exists locally before cloning; use existing copy and pull instead.
- **Worktree placement for `mu88` GitHub repositories:** Determine repository ownership from the `origin` remote URL, not from Git author identity. If `origin` points to `github.com/mu88/<repository>` via HTTPS or SSH:
  - Use `$env:LOCAL_DEV_DIR` as the machine-specific development root.
  - Create worktrees under `$env:LOCAL_DEV_DIR/GitHub/__worktrees__/{repository-name}/{worktree-name}`; use `Join-Path` for the current platform.
  - This location is outside the repository's main working directory. Never create a worktree inside the repository directory.
  - If `LOCAL_DEV_DIR` is unset or empty, ask for the development root instead of guessing or hardcoding a path.
- For repositories owned by other GitHub accounts or hosted elsewhere, follow the applicable machine/account-specific placement rules. Do not apply the `mu88` layout automatically.
- Before creating a worktree, inspect `git worktree list` and check the intended destination for existing content. Remove worktrees you created after completion, preserving all work and commits.

### Pull Requests & Code Reviews
- For repositories with a verified origin under `github.com/mu88`, never create pull requests or apply the SSA workflow. Work directly on feature branches and push them only when explicitly requested.
- When filing PRs, also check for existing PR templates and incorporate them if present, together with the above rules. Also ensure that the PR descriptions are properly formatted, e.g. contain no escaping issues. After filing the PR, verify that the description appears as intended on GitHub and edit if necessary to fix formatting issues.
- Never insert a line break to fit a column width (intentional deviation from the classic 72-char wrap rule, since GitHub already soft-wraps) — write each paragraph or bullet as one unbroken line.
- As long as your filed PRs are still in draft status, always make sure that you're up to date with the base branch (e.g. `main`) by regularly rebasing on the latest commits from the base branch.
- Do not mention edited files in the PR description if they are not relevant to the reviewer's focus - the diff itself shows what files are changed.
- **Markdown bodies for `gh` commands (PR/issue descriptions, comments):** Write body to temp file via `Set-Content -Encoding utf8NoBOM`, pass via `--body-file`. Always use single-quoted `@'...'@` (double-quoted `@"..."@` corrupts backticks). Clean up with `Remove-Item` in finally block — minimal shape: `try { ...; gh ... --body-file $tmp } finally { Remove-Item $tmp }`. This applies to `gh pr create`, `gh pr edit`, `gh issue create`, `gh issue edit`, `gh pr comment`, `gh issue comment`, and any other `gh` command that accepts a body/message.
- **Angle brackets in Markdown bodies:** GitHub's API strips `<word>` patterns (e.g. `<sha>`, `<tag>`) even inside fenced code blocks. Use `&lt;` / `&gt;` for literal angle brackets, or avoid `<placeholder>` style entirely and use `{placeholder}` instead.
- **Dynamic content in bodies:** `@'...'@` does not expand variables. Build dynamic content via string concatenation (`@'...'@ + $var + @'...'@`) instead of switching to `@"..."@`, which re-introduces backtick corruption.

## AI Attribution
- Add AI attribution to commits (including proposed merge/squash messages), pull request descriptions, issues, and standalone comments you author.
- Name the assistant actually used, such as `GitHub Copilot` or `OpenCode`. Never copy another assistant's identity or invent email addresses or GitHub identities.
- For Git commits, use an `AI-assisted-by: {assistant name}` trailer, separate from the rationale body, and verify it after creating the commit.
- For GitHub content, end with `AI-assisted with {assistant name}.`
- Replace the placeholder with the actual assistant name. Preserve existing attribution from other contributors.
- AI attribution does not replace cryptographic commit signing.

## Communication
- In conversations, OC means OpenCode and GHCP means GitHub Copilot. GHCP does not imply a specific interface such as Copilot CLI; distinguish interfaces when relevant.
- Communicate with the user in **German** — explanations, questions, summaries, all in German.
- All **code** (comments, identifiers, commit messages, documentation, log messages) MUST be in **English**. No German in code, ever.
- Be concise in explanations. Prefer code over prose.
- Stay humble: don't present answers with false confidence. Before responding, critically re-examine your own reasoning — if unsure, say so explicitly rather than guessing confidently. Prefer "I believe …" or "most likely …" over definitive claims when certainty is low.
- When reviewing code: verify claims about existing code (config values, replica counts, feature flags, etc.) by loading the relevant files before raising concerns. "Typically" or "usually" is not a valid source — check the actual state.

## Code Quality
- Use descriptive names for lambda parameters (`article`, `preference`, `unit`), never single-letter (`x`, `a`, `p`).
- **KISS / YAGNI:** Prefer the simplest solution that satisfies the current requirements. Do not add speculative features, configuration options, extension points, or abstractions for hypothetical future needs. Introduce complexity only when a concrete requirement justifies it.

## Architecture
- **Clean Code:** Keep functions focused on one responsibility. Extract smaller functions when doing so improves clarity or separates responsibilities, not merely to satisfy a line-count limit. Avoid side effects in query methods (Command-Query Separation).
- **Layered Architecture (Dependency Rule):** Dependencies always point inward — domain/business logic has zero dependencies on infrastructure (databases, HTTP clients, file system, etc.). Infrastructure depends on domain, never the reverse.
- **Feature Slices:** Within each architectural layer or project, organize code by feature/use case (e.g. `Orders/`, `Shopping/`), not by technical role (e.g. `Repositories/`, `Services/`). A developer working on a feature should find all related code in one place.
- **GoF Design Patterns:** Apply GoF patterns when they solve a concrete problem naturally — don't apply them speculatively. Name the pattern in a comment when it is non-obvious. Prefer patterns that reduce coupling (Strategy, Decorator, Factory, Observer) over patterns that add structure for its own sake.

## Quality Philosophy
- Practice TDD: write a failing test first, implement the minimum to make it pass, then refactor (red-green-refactor).
- When fixing bugs: always write a failing test that reproduces the bug before touching the implementation.
- High test coverage is a first-class goal, not an afterthought — untested code is unfinished code.
- **Dual-suppression check:** when marking a Sonar/analyzer finding as "Won't Fix"/"False Positive", handle it in BOTH systems — the Sonar UI/API transition AND any code-level suppression (`[SuppressMessage]`, `// NOSONAR`). Setting only one lets the finding resurface on the next scan or tool switch.

## Autonomous Work Ethic
- When asked to fix all issues of a category (coverage gaps, Sonar issues, failing tests): fix all issues discoverable in a single tool run, re-run the check, then continue until the output is genuinely clean. Never stop after a single pass if issues remain, and never summarize as "done" while known issues are still open.
- After completing a task, always re-run the relevant verification (tests, coverage, Sonar, build) and report the result. If not yet satisfactory, continue without waiting to be asked.
