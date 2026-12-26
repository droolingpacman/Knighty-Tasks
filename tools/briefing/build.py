"""Builds a briefing: a page about the project in the game's look, told by Vesper, as a PDF and a web page.

    python3 tools/briefing/build.py how-it-was-built --out FOLDER

Reads pages/<name>.html (the words) and style.css (the look), and writes to FOLDER:
    <name>.pdf          one tall page at a phone's width, so it only scrolls up and down
    <name>.html         the same for a browser, in one file, with Vesper moving and the copy button
    <name>_sheet_N.png  the PDF cut into columns, to look it over

Fails if the PDF isn't exactly one page or anything is wider than the screen. Needs Pillow, fontTools, brotli
(pip install fonttools brotli), Playwright for Node, and poppler's pdfinfo and pdftoppm.

Pictures are written in the page and the style as:
    {{sprite PATH xK [CROP]}}    pixel art, enlarged K times without blur
    {{shot PATH WIDTH [CROP]}}   a screenshot, scaled to WIDTH pixels
    {{ui NAME}} {{nav NAME}}     a piece of the UI kit, a menu icon
    {{face idle|closed|happy}}   Vesper's face, for a socket
CROP is left,top,right,bottom. PATH is from the project root; COMMIT:PATH takes the file as it was at that commit.
"""

import argparse
import base64
import functools
import io
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from fontTools import subset
from fontTools.pens.boundsPen import BoundsPen
from fontTools.ttLib import TTFont
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
FONT = ROOT / "assets/fonts/dotgothic16_bold.ttf"
VESPER = "assets/sprites/shop/vesper.png"
FRAME = 96
FACES = {"idle": (0, 0), "closed": (11, 0), "happy": (7, 1)}  ## Column and row in Vesper's sheet.
SIDE = 38  ## Room on each side of a letter, in font units (a pixel is 62.5).
SPACE = 300


def font():
	"""The game's font with each letter as wide as it's drawn. In the game every letter takes the same width, which
	leaves gaps around narrow ones (i, l, full stops) that look like stray spaces in a long text."""
	options = subset.Options(layout_features=[])
	f = TTFont(FONT)
	cut = subset.Subsetter(options)
	cut.populate(unicodes=list(range(0x20, 0x7F)))
	cut.subset(f)
	glyphs = f.getGlyphSet()
	bounds = {}
	for name in f.getGlyphOrder():
		pen = BoundsPen(glyphs)
		glyphs[name].draw(pen)
		bounds[name] = pen.bounds
	for name, box in bounds.items():
		if box is None:
			f["hmtx"][name] = (SPACE, 0)
			continue
		glyph = f["glyf"][name]
		glyph.coordinates.translate((SIDE - box[0], 0))
		glyph.recalcBounds(f["glyf"])
		f["hmtx"][name] = (round(box[2] - box[0] + 2 * SIDE), SIDE)
	f.flavor = "woff2"
	out = io.BytesIO()
	f.save(out)
	return "data:font/woff2;base64," + base64.b64encode(out.getvalue()).decode()


def load(path):
	if ":" not in path:
		return Image.open(ROOT / path)
	got = subprocess.run(["git", "show", path], cwd=ROOT, capture_output=True)
	if got.returncode:
		sys.exit(f"{path} isn't in this clone. Cloud sessions start with a short history: git fetch --unshallow origin")
	return Image.open(io.BytesIO(got.stdout))


def uri(img):
	out = io.BytesIO()
	img.save(out, "PNG", optimize=True)
	return "data:image/png;base64," + base64.b64encode(out.getvalue()).decode()


def sprite(path, times, crop=None):
	img = load(path).convert("RGBA")
	if crop:
		img = img.crop(crop)
	return uri(img.resize((img.width * times, img.height * times), Image.NEAREST))


def shot(path, width, crop=None):
	img = load(path).convert("RGB")
	if crop:
		img = img.crop(crop)
	img = img.resize((width, round(img.height * width / img.width)), Image.LANCZOS)
	return uri(img.quantize(200, dither=Image.Dither.NONE))


def picture(token):
	kind, *rest = token.split()
	crop = tuple(int(n) for n in rest[2].split(",")) if len(rest) > 2 else None
	if kind == "sprite":
		return sprite(rest[0], int(rest[1].lstrip("x")), crop)
	if kind == "shot":
		return shot(rest[0], int(rest[1]), crop)
	if kind == "ui":
		return sprite(f"assets/sprites/ui/{rest[0]}.png", 2)
	if kind == "nav":
		return sprite(f"assets/sprites/icons/nav/{rest[0]}.png", 4)
	if kind == "face":
		x, y = (n * FRAME for n in FACES[rest[0]])
		return sprite(VESPER, 4, (x + 26, y + 3, x + 72, y + 49))
	sys.exit(f"Unknown picture: {{{{{token}}}}}")


@functools.cache
def value(token):
	return font() if token == "font" else picture(token)


def fill(text):
	return re.sub(r"\{\{(.+?)\}\}", lambda match: value(match[1].strip()), text)


def assemble(page, web):
	"""The whole page as one file. The PDF leaves out what only a browser can do."""
	head, body = page.split("<body>", 1)
	style = (HERE / "style.css").read_text()
	if web:
		style += (HERE / "web.css").read_text()
		body = body.replace("</body>", "<script>\n" + (HERE / "web.js").read_text() + "</script>\n</body>")
	else:
		style += ".web{display:none}\n"
	return fill(head.replace("</head>", f"<style>\n{style}</style>\n</head>") + "<body>" + body)


def sheets(pdf, out, name, columns=5, parts=2):
	with tempfile.TemporaryDirectory() as folder:
		subprocess.run(["pdftoppm", "-r", "108", "-png", "-singlefile", pdf, f"{folder}/page"], check=True)
		Image.MAX_IMAGE_PIXELS = None
		img = Image.open(f"{folder}/page.png").convert("RGB")
	step = -(-img.height // (columns * parts))
	for part in range(parts):
		sheet = Image.new("RGB", (columns * (img.width + 10), step))
		for column in range(columns):
			y = (part * columns + column) * step
			sheet.paste(img.crop((0, y, img.width, y + step)), (column * (img.width + 10), 0))
		sheet.save(out / f"{name}_sheet_{part + 1}.png")


def main():
	args = argparse.ArgumentParser(description="Builds a briefing as a PDF and a web page.")
	args.add_argument("name", help="a page in tools/briefing/pages, without .html")
	args.add_argument("--out", type=Path, required=True, help="folder for the results; keep it outside the repository")
	args = args.parse_args()
	page = (HERE / "pages" / f"{args.name}.html").read_text()
	odd = sorted({c for c in page if ord(c) > 126})
	if odd:
		sys.exit(f"The font only has plain ASCII. Replace: {' '.join(odd)}")
	args.out.mkdir(parents=True, exist_ok=True)
	web, pdf = args.out / f"{args.name}.html", args.out / f"{args.name}.pdf"
	web.write_text(assemble(page, True))
	with tempfile.TemporaryDirectory() as folder:
		plain = Path(folder) / "print.html"
		plain.write_text(assemble(page, False))
		if subprocess.run(["node", HERE / "render.js", plain, pdf, web]).returncode:
			sys.exit("Not built: see above.")
	info = subprocess.run(["pdfinfo", pdf], capture_output=True, text=True, check=True).stdout
	pages = int(re.search(r"^Pages:\s+(\d+)", info, re.M)[1])
	if pages != 1:
		sys.exit(f"The PDF has {pages} pages; phones would swipe sideways between them. It must be one.")
	sheets(pdf, args.out, args.name)
	print(f"{pdf}: 1 page, {pdf.stat().st_size / 1e6:.1f} MB\n{web}: {web.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
	main()
