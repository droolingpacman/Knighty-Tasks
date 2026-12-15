# Git Guide for Knightly Tasks

A plain-English guide to how we use git on this project. Read the top section once; come back to the rest
as needed.

---

## 1. The 2-minute mental model

- **Git** is a time machine for a folder. It records snapshots of your files so you can see what changed,
  when and why, and go back if something breaks.
- **GitHub** is a website that stores a copy of that history online (backup + sharing + automation).
- A **repository ("repo")** is the project folder plus its full history. Ours is `droolingpacman/Knighty-Tasks`.
- A **commit** is one saved snapshot with a message describing it, like a save point in a game.
- A **branch** is a separate line of work. You make changes on a branch without touching the stable version,
  then merge them in when they're ready.
- **`main`** is the stable branch. The rule: *main should always build and work.*
- **Push** = upload your commits to GitHub. **Pull** = download new commits from GitHub.
- A **Pull Request (PR)** is a GitHub page that says "here are the changes on my branch, please review and merge
  them into main." It's where you look over my work before accepting it.

```
main:      o───o───────────o────   (stable)
                \         /
feature:         o──o──o─┘          (work in progress → merged via PR)
```

---

## 2. How we'll work together

1. I (Claude) do work on a **feature branch** (like `claude/...`), never directly on `main`.
2. I make **small commits** with clear messages as I go.
3. I **push** the branch to GitHub.
4. When a chunk is done, I open a **Pull Request** (only when you ask).
5. **You review it** on GitHub: read the description, look at the "Files changed" tab, download the APK the
   automated build produced, and try it on your phone.
6. If it's good, you click **"Merge"**. Now `main` has the new feature.
7. Repeat for the next milestone.

You're the project owner. Nothing lands in `main` without you clicking merge.

---

## 3. Commit message style

```
Short summary in imperative mood (≤ 50 chars)

Optional body explaining WHAT changed and WHY, wrapped at ~72 chars.
```

Good: `Add calendar view to Journal screen`
Bad: `stuff`, `fixed it`, `changes`

---

## 4. Commands you'll actually use

You may not need these for a while (GitHub's website and the GitHub Desktop app have buttons for most of it), but
here's what they mean:

| Command | What it does |
|---|---|
| `git clone https://github.com/droolingpacman/Knighty-Tasks` | Download the repo to your computer (first time only) |
| `git status` | "What's changed and not yet committed?" Use it all the time; it's harmless |
| `git log --oneline` | List recent commits |
| `git switch main` | Move to the main branch |
| `git pull` | Get the latest commits from GitHub |
| `git switch -c my-new-idea` | Create a new branch and move onto it |
| `git add <file>` / `git add .` | Stage changes (choose what goes in the next commit) |
| `git commit -m "Message"` | Save a snapshot |
| `git push -u origin my-new-idea` | Upload your branch to GitHub |
| `git diff` | Show exactly what lines changed |

**Staging** (`git add`) is a "shopping cart" step: you pick which changes go into the next commit, then
`git commit` checks out.

---

## 5. Safety rules

- **Never commit secrets** (passwords, API keys, signing keystores). The `.gitignore` file lists things git
  should ignore.
- **Commit often, push often.** Pushed work is backed up.
- **Don't panic.** Almost anything in git can be undone. If something looks weird, run `git status` and ask.
- **Avoid `--force`** unless you know exactly why you need it.

---

## 6. Glossary

| Term | Meaning |
|---|---|
| Working tree | Your files as they are right now |
| Staging area / index | The changes picked for the next commit |
| HEAD | "Where you are now," usually the latest commit on your current branch |
| Remote / origin | The copy on GitHub |
| Merge | Combine one branch's changes into another |
| Merge conflict | Two branches changed the same lines; a human picks which to keep |
| CI (GitHub Actions) | Automatic builds/tests that run on GitHub every time code is pushed |
