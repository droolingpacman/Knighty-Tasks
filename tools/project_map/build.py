"""Builds the project map: one web page that shows how the game, its documents, folders, history and plans fit together.

    python3 tools/project_map/build.py --build 411 --out FOLDER

--build is the number of the newest stable build. Writes to FOLDER:
    index.html              the whole page in one file
    wide_N.png, phone_N.png the page at a computer's and a phone's width, cut into columns, to look it over

page.html is the look and the text that rarely changes, words.json the words that follow the project. Everything that can be counted
is counted here. Stops, saying what to write, when words.json lacks a document, a day with commits or an item of the roadmap, or still
has one that's gone. Also stops if anything is wider than the screen. Needs Pillow, Playwright for Node and the whole history
(git fetch --unshallow origin).

Pictures are written in the page as {{ui NAME}}, {{nav NAME}}, {{icon NAME}}, {{land N}}, {{camp}} and {{chest COMMIT CROP}}.
"""

import argparse
import base64
import datetime
import io
import json
import os
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SPRITES = ROOT / "assets/sprites"
GITHUB = "https://github.com/droolingpacman/Knighty-Tasks/blob/main/"
SECTIONS = {  ## The roadmap's sections with tiles: the name on the map, and what the count is of.
	"Check on the phone": ("You are here", "to try on your phone"),
	"Next up": ("Next up", "items, in order"),
	"Planned": ("Planned", "bigger features"),
	"Later": ("Later", "big ideas"),
}
LANDS = [(0, 0), (0, 1), (1, 2), (1, 4), (1, 6)]  ## Column and row in docs/screenshots/biomes.png, a land for each part of the map.
CODE = {".gd", ".py", ".java"}


def git(*args):
	return subprocess.run(["git", *args], cwd=ROOT, stdout=subprocess.PIPE, check=True, env=os.environ | {"TZ": "UTC"}).stdout


def uri(img, kind="PNG", **options):
	out = io.BytesIO()
	img.save(out, kind, **options)
	return f"data:image/{kind.lower()};base64," + base64.b64encode(out.getvalue()).decode()


def enlarged(img, times):
	img = img.convert("RGBA")
	return uri(img.resize((img.width * times, img.height * times), Image.NEAREST), optimize=True)


def picture(kind, *rest):
	if kind == "font":
		return "data:font/ttf;base64," + base64.b64encode((ROOT / "assets/fonts/dotgothic16_bold.ttf").read_bytes()).decode()
	if kind == "ui":
		return enlarged(Image.open(SPRITES / f"ui/{rest[0]}.png"), 2)
	if kind == "nav":
		return enlarged(Image.open(SPRITES / f"icons/nav/{rest[0]}.png"), 4)
	if kind == "icon":
		return enlarged(Image.open(SPRITES / f"icons/{rest[0]}.png"), 3)
	if kind == "chest":
		old = Image.open(io.BytesIO(git("show", f"{rest[0]}:assets/sprites/props/chest.png")))
		return enlarged(old.crop(tuple(int(n) for n in rest[1].split(","))), 4)
	if kind == "camp":
		return uri(Image.open(ROOT / "docs/screenshots/camp.png").convert("RGB").crop((0, 250, 720, 980)), "WEBP", quality=88)
	if kind == "land":
		x, y = LANDS[int(rest[0])]
		land = Image.open(ROOT / "docs/screenshots/biomes.png").convert("RGB").crop((x * 480, y * 348 + 20, x * 480 + 480, y * 348 + 330))
		return uri(land.resize((960, 620), Image.NEAREST), "WEBP", quality=85)
	sys.exit(f"Unknown picture: {kind}")


def compare(what, written, real, wrong):
	"""Notes what words.json lacks, and what it has that the project doesn't any more."""
	wrong += [f"{what}: write about {name!r}" for name in real if name not in written]
	wrong += [f"{what}: {name!r} is gone, take it out" for name in written if name not in real]


def roadmap():
	"""The headings of each section, and how many bullets it has."""
	heads, bullets, section = {}, Counter(), None
	for line in (ROOT / "docs/ROADMAP.md").read_text().splitlines():
		if line.startswith("## "):
			section = line[3:].strip()
			heads[section] = []
		elif line.startswith("### "):
			heads[section].append(line[4:].strip())
		elif line.startswith("- "):
			bullets[section] += 1
	return heads, bullets


def spelled(day):
	return f"{day:%B} {day.day}"


def history(written, wrong):
	"""A row for each entry of "days" (a date, or FIRST..LAST), and the figures for the page."""
	if git("rev-parse", "--is-shallow-repository").strip() == b"true":
		sys.exit("This clone has a short history, so the counts would be wrong: git fetch --unshallow origin")
	dates = git("-c", "log.showSignature=false", "log", "--date=format-local:%Y-%m-%d", "--format=%cd").decode().split()
	counts = Counter(datetime.date.fromisoformat(d) for d in dates)
	rows, covered = [], set()
	for key, text in written.items():
		first, last = (datetime.date.fromisoformat(d) for d in (key.split("..") * 2)[:2])
		mine = {d for d in counts if first <= d <= last}
		covered |= mine
		if not mine:
			wrong.append(f"days: {key} has no commits, take it out")
		label = f"{first:%b} {first.day}" + ("" if first == last else f"-{last.day}" if first.month == last.month else f" - {last:%b} {last.day}")
		rows.append([label, sum(counts[d] for d in mine), text])
	wrong += [f"days: write about {d} ({counts[d]} commits)" for d in sorted(counts) if d not in covered]
	first, last = min(counts), max(counts)
	idle = [d for n in range((last - first).days) if (d := first + datetime.timedelta(n)) not in counts]
	gaps = f" There were none on {' or '.join(spelled(d) for d in idle)}." if 0 < len(idle) < 4 else f" {len(idle)} days had none." if idle else ""
	sessions = set(re.findall(r"^Claude-Session: \S*?(session_\w+)", git("log", "--format=%B").decode(), re.M))
	return rows, {"commits": len(dates), "workdays": len(counts), "sessions": len(sessions), "first": spelled(first), "gaps": gaps}


def lines(folder):
	"""How much code of the project's own a folder has. Skills copied from elsewhere bring theirs along."""
	if folder == ".claude/":
		return 0
	files = [ROOT / f for f in git("ls-files", folder).decode().splitlines() if Path(f).suffix in CODE and "/archive/" not in f]
	return sum(len(f.read_text().splitlines()) for f in files)


def gather(build):
	words, wrong = json.loads((HERE / "words.json").read_text()), []
	rows, facts = history(words["days"], wrong)

	docs = {f"docs/{p.name}": p for p in sorted((ROOT / "docs").glob("*.md"))} | {"README.md": ROOT / "README.md"}
	compare("documents", [d for group in words["documents"].values() for d in group], docs, wrong)
	long = {name: len(path.read_text().split()) for name, path in docs.items()}
	tree = [[group, [[d, text, long.get(d, 0)] for d, text in own.items()]] for group, own in words["documents"].items()]

	heads, bullets = roadmap()
	road = [["Behind you", "Settled or shipped", words["done"]]]
	for section, (name, unit) in SECTIONS.items():
		tiles, real = words["roadmap"][section], [h for h in heads.get(section, []) if h not in words["roadmap_groups"]]
		compare(f"roadmap, {section}", tiles, real, wrong)
		road.append([name, f"{len(real)} {unit}", [tiles[h] for h in real if h in tiles]])

	wrong += [f"folders: {f} is gone, take it out" for f in words["folders"] if not (ROOT / f).is_dir()]
	shortcuts = {p.parent.name for p in (ROOT / ".claude/skills").glob("*/SKILL.md")}
	wrong += [f"shortcuts: {s[0]} is gone, take it out" for s in words["shortcuts"] if s[0][1:] not in shortcuts]
	if wrong:
		sys.exit("tools/project_map/words.json is behind the project:\n  " + "\n  ".join(wrong))

	tests = sum(len(re.findall(r"^func test_", p.read_text(), re.M)) for p in (ROOT / "tests").glob("test_*.gd"))
	folders = [[f, text.replace("{{tests}}", str(tests)), lines(f)] for f, text in words["folders"].items()]
	today = datetime.datetime.now(datetime.timezone.utc)
	data = {"documents": tree, "longest": max(long.values()), "folders": folders, "days": rows, "who": words["who"], "road": road, "shortcuts": words["shortcuts"]}
	return facts | {
		"data": json.dumps(data), "build": build, "tests": tests, "documents": len(docs), "ideas": bullets["Ideas"], "bugs": bullets["Bugs"],
		"date": f"{spelled(today)}, {today.year}", "gh": GITHUB,
	}


def sheet(path, columns):
	"""Cuts a tall screenshot into columns side by side."""
	img = Image.open(path).convert("RGB")
	step = -(-img.height // columns)
	out = Image.new("RGB", (columns * (img.width + 10), step))
	for n in range(columns):
		out.paste(img.crop((0, n * step, img.width, min(img.height, (n + 1) * step))), (n * (img.width + 10), 0))
	out.save(path)


def main():
	args = argparse.ArgumentParser(description="Builds the project map as a web page.")
	args.add_argument("--build", type=int, required=True, help="the number of the newest stable build")
	args.add_argument("--out", type=Path, required=True, help="folder for the results; keep it outside the repository")
	args = args.parse_args()
	facts = gather(args.build)
	page = re.sub(r"\{\{(.+?)\}\}", lambda m: str(facts[m[1]]) if m[1] in facts else picture(*m[1].split()), (HERE / "page.html").read_text())
	args.out.mkdir(parents=True, exist_ok=True)
	(args.out / "index.html").write_text(page)
	if subprocess.run(["node", HERE / "look.js", args.out.resolve()]).returncode:
		sys.exit("The page needs mending: see above.")
	for path in sorted(args.out.glob("wide_*.png")):
		sheet(path, 2)
	for path in sorted(args.out.glob("phone_*.png")):
		sheet(path, 5)
	print(f"{args.out / 'index.html'}: {len(page) / 1e6:.1f} MB")


if __name__ == "__main__":
	main()
