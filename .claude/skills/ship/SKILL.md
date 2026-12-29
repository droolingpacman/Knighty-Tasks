---
name: ship
description: Publish the current work to the stable channel by fast-forwarding main. Only when the user asks.
disable-model-invocation: true
---
Ship the current branch to stable:

1. `git status` must be clean and the branch pushed. Run the tests; they must pass.
2. Ask the `reviewer` subagent to review `origin/main...HEAD`. Fix anything serious first, or tell the user.
3. Check that the latest CI run on this branch passed (`gh api "repos/droolingpacman/Knighty-Tasks/actions/runs?branch=<branch>&per_page=1"`).
4. `git fetch origin main`, confirm main is an ancestor (`git merge-base --is-ancestor origin/main HEAD`),
   then `git push origin HEAD:main`. If main has commits this branch lacks, merge `origin/main` in first,
   test, and push the branch again.
5. Wait for the main CI run and confirm the stable release shows the new build number:
   `gh api repos/droolingpacman/Knighty-Tasks/releases --jq '.[] | [.tag_name, .name] | @tsv'`.
6. Move the shipped items to "Recently done" in docs/ROADMAP.md, or to "Check on the phone" if the user still has to judge them there.

Tell the user the new stable build number.
