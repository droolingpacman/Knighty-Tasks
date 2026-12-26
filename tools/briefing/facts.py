"""Prints the figures a briefing needs, counted from git and the project's files.

    python3 tools/briefing/facts.py [--since DATE_OR_COMMIT]

--since counts only the commits after that point, for a briefing that picks up where the last one stopped.
Needs the whole history: git fetch --unshallow origin
"""

import argparse
import json
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def git(*args):
	return subprocess.run(["git", *args], cwd=ROOT, stdout=subprocess.PIPE, text=True, check=True).stdout


def words(paths):
	return sum(len(p.read_text().split()) for p in paths)


def main():
	args = argparse.ArgumentParser(description="Figures for a briefing.")
	args.add_argument("--since", help="a date (2026-12-26) or a commit")
	since = args.parse_args().since
	if git("rev-parse", "--is-shallow-repository").strip() == "true":
		sys.exit("This clone has a short history, so the counts would be wrong: git fetch --unshallow origin")
	span = ["HEAD"]
	if since:
		span = [f"--since={since}T00:00:00Z", "HEAD"] if re.fullmatch(r"\d{4}-\d\d-\d\d", since) else [f"{since}..HEAD"]
	days = [line[:10] for line in git("-c", "log.showSignature=false", "log", "--date=format-local:%Y-%m-%d", "--format=%cd", *span).split()]
	if not days:
		sys.exit("No commits in that span.")
	sessions = set(re.findall(r"^Claude-Session: \S*?(session_\w+)", git("log", "--format=%B", *span), re.M))
	print(f"Commits: {len(days)}, {min(days)} to {max(days)}, from {len(sessions)} sessions (dates are UTC)")
	for day, count in sorted(Counter(days).items()):
		print(f"  {day}  {count}")
	tests = sum(len(re.findall(r"^func test_", p.read_text(), re.M)) for p in (ROOT / "tests").glob("test_*.gd"))
	scripts = [ROOT / p for p in git("ls-files", "*.gd").split()]
	docs = sorted((ROOT / "docs").glob("*.md"))
	skills = {p.parent.name for p in (ROOT / ".claude/skills").glob("*/SKILL.md")}
	borrowed = skills & set(json.loads((ROOT / "skills-lock.json").read_text())["skills"])
	print(f"Tests: {tests}")
	print(f"GDScript: {sum(len(p.read_text().splitlines()) for p in scripts)} lines in {len(scripts)} files")
	print(f"CLAUDE.md: {words([ROOT / 'CLAUDE.md'])} words; {len(docs)} docs: {words(docs)} words")
	print(f"Skills: {len(skills)}, {len(borrowed)} from other projects")
	print(f"Subagents: {len(list((ROOT / '.claude/agents').glob('*.md')))}")
	print(f"Saves from older builds: {len(list((ROOT / 'tests/saves').glob('*.json')))}")


if __name__ == "__main__":
	main()
