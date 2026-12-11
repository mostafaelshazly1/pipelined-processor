# GitHub setup (done once, by one person)

Steps in order. Takes about 20 minutes.

## 1. Create the repository

1. github.com → **+** → **New repository**.
2. Name: `pipelined-processor` (or any name). Visibility: **Private** (keep it private until grading is over).
3. **Do not** tick "Add a README", ".gitignore" or "license": this folder already has them.
4. Click **Create repository** and copy the URL (`https://github.com/<you>/pipelined-processor.git`).

## 2. Push this skeleton

In a terminal, inside this folder:
```bash
git init -b main
git add .
git commit -m "build: initial project skeleton"
git remote add origin https://github.com/<you>/pipelined-processor.git
git push -u origin main
```

## 3. Add the team

Settings → **Collaborators** → **Add people** → add the three teammates (role *Write*). Each one accepts the email invite, then:
```bash
git clone https://github.com/<you>/pipelined-processor.git
```
The usernames are already in `docs/TEAM.md` and `.github/CODEOWNERS`.

## 4. Protect `main`

Settings → **Branches** → **Add branch ruleset** (or "Add rule"), target `main`:
- ✅ Require a pull request before merging, with **1 approval**
- ✅ Block force pushes
- ✅ Restrict deletions

Settings → **General** → Pull Requests: allow **Squash merging** only, and tick **Automatically delete head branches**.

> Private repositories on a free personal account may not enforce rulesets. If GitHub shows that warning, keep the rule as a team agreement: nobody pushes to `main`.

## 5. Labels

Issues → **Labels**. Add these:

| Label | For |
|---|---|
| `fetch` `decode` `execute` `mem-wb` `integration` `tools` | area |
| `rtl` `testbench` `docs` | kind |
| `bug` | something is wrong |
| `design-change` | changes the Phase 1 design (see CONTRIBUTING §7) |
| `bonus` | dynamic prediction |

## 6. Project board

**Projects** → **New project** → *Board*. Columns: **Todo · In progress · In review · Done**. Link it to the repo.

Create one issue per unit with the template *Module task* (it is in `.github/ISSUE_TEMPLATE/`), assign it to its owner from `docs/TEAM.md`, and add it to the board. That is about 26 issues: one per RTL file, plus assembler, system test and Quartus.

## 7. Everyone's first day

```bash
git clone <url>
cd pipelined-processor
git checkout -b feature/<your-first-unit>
```
In ModelSim: `cd <repo folder>`, then `do sim/compile.do`. Every skeleton must compile.
