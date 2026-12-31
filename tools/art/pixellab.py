"""Generates characters, props and single images with the PixelLab API from characters.json, props.json
and images.json, and keeps the raw frames.

Usage: python3 tools/art/pixellab.py [--redo-anims] [--portraits] [name ...]
       python3 tools/art/pixellab.py --tries FOLDER IMAGE SEED [SEED ...]
       python3 tools/art/pixellab.py --refine NAME SEED [SEED ...] [--words "WHAT IT IS"]
       python3 tools/art/pixellab.py --sheet FOLDER [--fours]
       python3 tools/art/pixellab.py --left      how many generations are left this month (free)
  --redo-anims  delete the named characters' animations on PixelLab and draw them again
  --portraits   draw new outfits' pictures only, to look at before animating them
  --tries       draw one image of images.json once per seed into candidates/FOLDER/, and all of them side by side in
                candidates/FOLDER/IMAGE_tries.png. --pick FOLDER IMAGE SEED then keeps one: it's copied into place
                and its seed must be put in images.json. An outfit's picture is named OUTFIT/IMAGE (halloween/portrait)
  --refine      finish a piece of the forge (forged/NAME.png), 1 generation a seed: its shape and colors stay, the shading and small
                things are PixelLab's. They go to candidates/forged/, and side by side after the forge's own in NAME_tries.png
  --sheet       draw many different pictures at once, those of candidates/FOLDER/words.json that have no drawing yet, and
                lay them out in candidates/FOLDER/board.png. 10 to 15 generations for the whole sheet (64 pictures at 32 px,
                16 at 64 px); with --fours, 1 for every four. When to use which: the art-batch skill

Each character is drawn from its text description, then animated facing one way. Results go to
tools/art/pixellab/<name>/ (frames as exported by PixelLab, plus job.json). A character whose folder
already holds its frames is skipped, so reruns spend nothing; characters.py turns the frames into
game sheets. Costs about 2 generations per character and 1 per animation (up to 64 px).

A prop is drawn as a map object, one image per state (closed, open...), each costing 1 generation; the
states after the first take their colors from the first so they match. They go to
tools/art/pixellab/<name>/<state>.png, and chest.py and the like build sheets from them.

images.json holds folders of single images (the shopkeeper, the shop's shelves, the icons), 1
generation each, and animations made from them. They go to tools/art/pixellab/<folder>/<image>.png and
<folder>/<animation>/NN.png; shop.py and technique_icons.py turn them into game art. A folder's outfits are edits of
its locked images (`outfit_from`), so the face stays the same: see docs/VESPER.md and docs/ALISTAIR.md.

The API key is never stored here: requests carry a placeholder that the session's network proxy
replaces with the saved key (or set PIXELLAB_API_KEY when running elsewhere).
"""
import base64
import hashlib
import io
import json
import math
import os
import shutil
import sys
import time
import urllib.error
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor

from PIL import Image, ImageDraw

API = "https://api.pixellab.ai/v2"
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "pixellab")
DONE_STATES = ("completed", "complete", "succeeded", "success", "failed", "error", "cancelled")


def call(method, path, body=None, raw=False):
	headers = {"Authorization": "Bearer " + os.environ.get("PIXELLAB_API_KEY", "proxy-injected"),
		"Content-Type": "application/json"}
	data = json.dumps(body).encode() if body is not None else None
	while True:
		req = urllib.request.Request(API + path, method=method, headers=headers, data=data)
		try:
			with urllib.request.urlopen(req, timeout=180) as r:
				payload = r.read()
				return payload if raw or not payload else json.loads(payload)
		except urllib.error.HTTPError as e:
			if e.code == 429:  # One job at a time on the free tier.
				time.sleep(20)
				continue
			raise SystemExit("PixelLab %s %s: HTTP %d %s" % (method, path, e.code, e.read().decode()[:600]))


def wait(job_id):
	while True:
		r = call("GET", "/background-jobs/" + job_id)
		if str(r.get("status", "")).lower() in DONE_STATES:
			if str(r.get("status")).lower() not in ("completed", "complete", "succeeded", "success"):
				raise SystemExit("PixelLab job %s ended %s" % (job_id, r.get("status")))
			return r
		time.sleep(10)


def add_sword(im, hand, tip):
	"""Paints a sword from the fist at `hand` to `tip`: a 2-px glowing blade, a cross guard and a grip, inked.
	PixelLab leaves weapons out of characters this small; animating from a frame that holds one keeps it."""
	blade = ((226, 252, 255, 255), (110, 214, 232, 255))
	grip, guard = (70, 50, 40, 255), (176, 146, 92, 255)
	hx, hy = hand
	length = math.hypot(tip[0] - hx, tip[1] - hy)
	ux, uy = (tip[0] - hx) / length, (tip[1] - hy) / length
	px = im.load()
	painted = set()
	for y in range(im.height):
		for x in range(im.width):
			vx, vy = x - hx, y - hy
			t, s = vx * ux + vy * uy, vx * -uy + vy * ux  # Along the blade, and across it.
			color = None
			if 2.0 <= t <= length + 0.5 and abs(s) < 1.0 - max(0.0, t - length + 1.2) and -1.0 <= s:
				color = blade[0] if s < 0 or t > length - 2 else blade[1]
			elif 0.6 <= t < 2.0 and abs(s) <= 2.6:
				color = guard
			elif -2.6 <= t < 0.6 and abs(s) < 0.8 and px[x, y][3] == 0:
				color = grip
			if color:
				px[x, y] = color
				painted.add((x, y))
	for x, y in painted:
		for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
			if 0 <= q[0] < im.width and 0 <= q[1] < im.height and px[q][3] == 0:
				px[q] = (11, 12, 16, 255)
	return im


def start_frame(folder, spec):
	"""The character's base frame padded to the animation canvas, with its sword painted in (start.png)."""
	base = Image.open(os.path.join(folder, "Idle", "rotations", spec["facing"] + ".png")).convert("RGBA")
	pad = spec["sword"]["pad"]
	frame = Image.new("RGBA", (base.width + 2 * pad, base.height + 2 * pad))
	frame.alpha_composite(base, (pad, pad))
	hand, tip = spec["sword"]["hand"], spec["sword"]["tip"]
	add_sword(frame, (hand[0] + pad, hand[1] + pad), (tip[0] + pad, tip[1] + pad))
	frame.save(os.path.join(folder, "start.png"))
	buf = io.BytesIO()
	frame.save(buf, "PNG")
	return {"type": "base64", "base64": base64.b64encode(buf.getvalue()).decode()}


def export(folder, character_id):
	data = call("GET", "/characters/%s/zip" % character_id, raw=True)
	with zipfile.ZipFile(io.BytesIO(data)) as z:
		for info in z.infolist():
			if info.filename.endswith(".png"):
				target = os.path.join(folder, info.filename)
				os.makedirs(os.path.dirname(target), exist_ok=True)
				open(target, "wb").write(z.read(info))


def log(*parts):
	print(time.strftime("%H:%M:%S"), *parts, flush=True)


def generate(name, spec):
	folder = os.path.join(OUT, name)
	job_path = os.path.join(folder, "job.json")
	os.makedirs(folder, exist_ok=True)
	job = json.load(open(job_path)) if os.path.exists(job_path) else {}
	def save():
		json.dump(job, open(job_path, "w"), indent=1, sort_keys=True)
	if "character_id" not in job:
		r = call("POST", "/create-character-v3", {"description": spec["description"], "view": "side",
			"image_size": {"width": spec["size"], "height": spec["size"]}, "name": "kt-" + name})
		job.update(character_id=r["character_id"], create_job=r["background_job_id"])
		save()
		log(name, "drawing")
	if not job.get("created"):
		wait(job["create_job"])
		job["created"] = True
		save()
	extra = {}
	if "sword" in spec:
		export(folder, job["character_id"])
		extra["custom_start_frame"] = start_frame(folder, spec)
	for anim, (action, frames) in spec["anims"].items():
		key = "anim_" + anim
		if key not in job:
			r = call("POST", "/animate-character", {"character_id": job["character_id"], "mode": "pixminimax",
				"animation_name": anim, "action_description": action, "frame_count": frames,
				"directions": [spec["facing"]], **extra})
			job[key] = r.get("background_job_ids") or [r["background_job_id"]]
			save()
			log(name, "animating", anim)
		for j in job[key]:
			wait(j)
	export(folder, job["character_id"])
	job["exported"] = True
	save()
	log(name, "saved")


def image_of(job_id):
	"""The PNG a finished one-image job made."""
	return decode(wait(job_id)["last_response"]["image"])


def generate_prop(name, spec):
	folder = os.path.join(OUT, name)
	job_path = os.path.join(folder, "job.json")
	os.makedirs(folder, exist_ok=True)
	job = json.load(open(job_path)) if os.path.exists(job_path) else {}
	first = None
	for state, description in spec["states"].items():
		path = os.path.join(folder, state + ".png")
		if not os.path.exists(path):
			body = {"description": description, "view": spec["view"],
				"image_size": {"width": spec["size"], "height": spec["size"]}}
			if first:
				body["color_image"] = {"type": "base64",
					"base64": base64.b64encode(open(first, "rb").read()).decode()}
			r = call("POST", "/map-objects", body)
			job[state] = r["background_job_id"]
			json.dump(job, open(job_path, "w"), indent=1, sort_keys=True)
			log(name, "drawing", state)
			data = image_of(job[state]) # before opening the file: a failed job must not leave an empty one
			open(path, "wb").write(data)
		first = first or path
	log(name, "saved")


def decode(img):
	"""PNG bytes of an image as the API returns it (a base64 string or an object holding one)."""
	return base64.b64decode((img if isinstance(img, str) else img["base64"]).split(",")[-1])


def start(name):
	"""The picture an edit starts from: one of PixelLab's, or with `forged/` before its name, one the forge drew (forge.py)."""
	return os.path.join(HERE if name.startswith("forged/") else OUT, name + ".png")


def draw(spec, info, seed):
	"""PNG bytes of one image of images.json: an edit of another picture, or drawn from its words."""
	style = info.get("style", spec["style"])
	edited = info.get("edit_of", spec.get("edit_of"))
	if edited:
		source = base64.b64encode(open(start(edited), "rb").read()).decode()
		r = call("POST", "/edit-image-pixen", {"image": {"type": "base64", "base64": source},
			"description": style.replace("%s", info["description"]), "seed": seed, "no_background": True})
		return image_of(r["background_job_id"])
	body = {"description": style + info["description"], "image_size": dict(zip(("width", "height"), info.get("size", spec["size"]))),
		**info.get("options", spec["options"])}
	if seed is not None:
		body["seed"] = seed
	return decode(call("POST", "/create-image-pixen", body)["image"])


def tries(images, folder, image, seeds):
	"""Draws an image with several seeds, side by side in the seeds' order (1 generation each; ones already drawn are kept)."""
	spec = images[folder]
	target = os.path.join(OUT, "candidates", folder)
	os.makedirs(target, exist_ok=True)
	if "/" in image: # OUTFIT/IMAGE
		outfit, base = image.split("/")
		info = dict(outfit_image(outfit, base)(spec), edit_of="%s/%s" % (folder, base))
	else:
		info = spec["images"][image]
	image = image.replace("/", "_")
	def one(seed):
		path = os.path.join(target, "%s_%s.png" % (image, seed))
		if not os.path.exists(path):
			data = draw(spec, info, int(seed))
			open(path, "wb").write(data)
		return Image.open(path).convert("RGBA")
	with ThreadPoolExecutor(4) as pool:
		drawn = list(pool.map(one, seeds))
	if folder == "forged": # what it was, to see whether it got better
		drawn.insert(0, Image.open(start("forged/" + image)).convert("RGBA"))
	zoom = max(1, 256 // drawn[0].width)
	wide, high = drawn[0].width * zoom + 8, drawn[0].height * zoom + 8
	board = Image.new("RGB", (wide * len(drawn), high), (58, 46, 60))
	for i, im in enumerate(drawn):
		im = im.resize((im.width * zoom, im.height * zoom), Image.NEAREST)
		board.paste(im, (i * wide + 4, 4), im)
	path = os.path.join(target, image + "_tries.png")
	board.save(path)
	log("seeds", *seeds, "side by side in", path)


REFINE = ("Refine this %s with crisp hand-pixelled shading, richer materials, worn edges and small details. Dark fantasy pixel art, thick near-black outline, "
	"light from the upper left. Same object, same shape, same outline, same colors, same place.")


def refine(name, seeds, words):
	"""Has PixelLab finish what the forge drew (1 generation a seed)."""
	path = start("forged/" + name)
	if not os.path.exists(path):
		sys.exit("No %s: draw it first with forge.py %s" % (os.path.relpath(path, HERE), name))
	size = Image.open(path).size
	if min(size) < 32 or max(size) > 256: # one frame of a small thing, not a row of them
		sys.exit("%s is %d by %d: only a single picture of 32 to 256 px can be refined" % (name, *size))
	left = call("GET", "/balance")["subscription"]["generations"]
	new = [s for s in seeds if not os.path.exists(os.path.join(OUT, "candidates", "forged", "%s_%s.png" % (name, s)))]
	if left < len(new):
		sys.exit("%d tries, but only %g generations are left this month" % (len(new), left))
	info = {"edit_of": "forged/" + name, "description": words or name.replace("_", " ")}
	tries({"forged": {"style": REFINE, "images": {name: info}}}, "forged", name, seeds)


def slots(size):
	"""How many pictures one sheet holds at a size, and what the sheet costs."""
	held = 64 if size <= 42 else 16 if size <= 85 else 4
	return held, 10 if size <= 32 or 43 <= size <= 64 or 86 <= size <= 128 else 15


def sheet(folder, fours):
	"""Draws the pictures of candidates/FOLDER/words.json that aren't there yet, many to a drawing, and a board of them all."""
	target = os.path.join(OUT, "candidates", folder)
	words = json.load(open(os.path.join(target, "words.json")))
	items, size = words["items"], words.get("size", 32)
	missing = [n for n in items if not os.path.exists(os.path.join(target, n + ".png"))]
	if os.path.exists(os.path.join(target, "job.json")): # a sheet that broke off
		draw_sheet(target, words, missing, size)
	elif missing and fours:
		groups = [missing[i:i + 4] for i in range(0, len(missing), 4)]
		with ThreadPoolExecutor(3) as pool:
			list(pool.map(lambda group: draw_four(target, words, group, size), groups))
	elif missing:
		draw_sheet(target, words, missing, size)
	board(target, list(items), size)
	log("generations left:", call("GET", "/balance")["subscription"]["generations"])


def draw_four(target, words, names, size):
	"""Up to four pictures as the quarters of one image (1 generation)."""
	corners = ("Top left", "Top right", "Bottom left", "Bottom right")
	text = words["style"] + " %d separate objects in a 2 by 2 grid, each alone in its own square with empty space around it, all the same size. " % len(names)
	text += ". ".join("%s: %s" % (c, words["items"][n]) for c, n in zip(corners, names))
	drawn = decode(call("POST", "/create-image-pixen", {"description": text, "image_size": {"width": size * 2, "height": size * 2},
		"no_background": True, "detail": "medium detail"})["image"])
	im = Image.open(io.BytesIO(drawn)).convert("RGBA")
	for i, name in enumerate(names):
		x, y = i % 2 * size, i // 2 * size
		im.crop((x, y, x + size, y + size)).save(os.path.join(target, name + ".png"))


def draw_sheet(target, words, names, size):
	"""One sheet of different pictures. Slots left over draw the same words again, as NAME_b, NAME_c... job.json remembers a
	sheet that's paid for, so a run that broke off goes on with it."""
	job_path = os.path.join(target, "job.json")
	if os.path.exists(job_path):
		job = json.load(open(job_path))
	else:
		held, cost = slots(size)
		left = call("GET", "/balance")["subscription"]["generations"]
		if len(names) > held or left < cost:
			sys.exit("%d pictures to draw, but a sheet at %d px holds %d and costs %d generations; %g are left" % (len(names), size, held, cost, left))
		filled = {n + suffix: words["items"][n] for suffix in [""] + ["_" + c for c in "bcdefghijklmnopqrstuvwxyz"] for n in names}
		filled = dict(list(filled.items())[:held])
		job = call("POST", "/create-1-direction-object", {"description": words["style"], "size": size, "view": "sidescroller",
			"item_descriptions": list(filled.values())})
		job = {"object": job["object_id"], "job": job["background_job_id"], "names": list(filled)}
		json.dump(job, open(job_path, "w"))
		log("drawing a sheet of", len(filled))
	if "kept" not in job:
		try:
			wait(job["job"])
		except SystemExit: # it failed, and a failed job isn't charged
			os.remove(job_path)
			raise
		# a sheet waits in review: only what's kept can be downloaded, each as an object of its own, in the slots' order
		job["kept"] = call("POST", "/objects/%s/select-frames" % job["object"], {"indices": list(range(len(job["names"])))})["created_object_ids"]
		json.dump(job, open(job_path, "w"))
	def save(item):
		name, kept = item
		files = zipfile.ZipFile(io.BytesIO(call("GET", "/objects/%s/zip" % kept, raw=True)))
		png = next(n for n in files.namelist() if n.endswith(".png"))
		open(os.path.join(target, name + ".png"), "wb").write(files.read(png))
	with ThreadPoolExecutor(6) as pool:
		list(pool.map(save, zip(job["names"], job["kept"])))
	os.remove(job_path)


def board(target, names, size):
	"""Every picture of a batch with its name, six to a row, a second drawing of one beside the first."""
	shown = sorted((f[:-4] for f in os.listdir(target) if f.endswith(".png") and f != "board.png"),
		key=lambda n: (names.index(n if n in names else n.rsplit("_", 1)[0]), n))
	zoom = max(1, 128 // size)
	wide, high = max(size * zoom, 128) + 16, size * zoom + 28
	im = Image.new("RGB", (wide * 6, high * -(-len(shown) // 6)), (24, 26, 32))
	draw_on = ImageDraw.Draw(im)
	for i, name in enumerate(shown):
		x, y = i % 6 * wide + 8, i // 6 * high
		one = Image.open(os.path.join(target, name + ".png")).convert("RGBA")
		one = one.resize((one.width * zoom, one.height * zoom), Image.NEAREST)
		im.paste(one, (x, y + 4), one)
		draw_on.text((x, y + high - 18), name, fill=(220, 220, 225))
	path = os.path.join(target, "board.png")
	im.save(path)
	log(len(shown), "pictures side by side in", path)


def pick(folder, image, seed):
	"""Puts a try in place as the image the art scripts read."""
	flat = image.replace("/", "_")
	target = os.path.join(OUT, folder, ("outfits/" if "/" in image else "") + image + ".png")
	os.makedirs(os.path.dirname(target), exist_ok=True)
	shutil.move(os.path.join(OUT, "candidates", folder, "%s_%s.png" % (flat, seed)), target)
	board = os.path.join(OUT, "candidates", folder, flat + "_tries.png")
	if os.path.exists(board):
		os.remove(board)
	log("now set \"seed\": %s for %s in images.json" % (seed, image))


def generate_images(name, spec):
	folder = os.path.join(OUT, name)
	os.makedirs(folder, exist_ok=True)
	if "edit_of" in spec:
		generate_edits(folder, name, spec)
		return
	for image, info in spec["images"].items():
		path = os.path.join(folder, image + ".png")
		if os.path.exists(path):
			continue
		if "pad_of" in info: # another picture with room around it, for wings: its middle and its feet's row stay
			pad(info["pad_of"], info["size"]).save(path)
			continue
		log(name, "drawing", image)
		data = draw(spec, info, info.get("seed"))
		open(path, "wb").write(data)
	def move(item):
		anim, (image, motion, frames) = item
		animate(name, os.path.join(folder, image + ".png"), os.path.join(folder, anim), motion, frames,
			spec["images"][image].get("subject", spec.get("subject")), spec.get("direction", "south"))
	with ThreadPoolExecutor(10) as pool:
		list(pool.map(move, spec.get("anims", {}).items()))
	log(name, "saved")


def pad(image, size):
	"""A picture on a bigger canvas, in the middle and as far above the bottom edge as leaves the same room over it."""
	im = Image.open(os.path.join(OUT, image + ".png")).convert("RGBA")
	out = Image.new("RGBA", tuple(size))
	out.alpha_composite(im, ((size[0] - im.width) // 2, (size[1] - im.height) * 2 // 3))
	return out


def generate_edits(folder, name, spec):
	"""Draws each image as an edit of one picture, `edit_of` (1 generation each): the rest of it stays the same."""
	for image, info in spec["images"].items():
		path = os.path.join(folder, image + ".png")
		if os.path.exists(path):
			continue
		log(name, "drawing", image)
		data = draw(spec, info, info["seed"]) # before opening the file, as above
		open(path, "wb").write(data)
	log(name, "saved")


def animate(name, image, target, motion, frames, subject, direction="south"):
	"""Animates an image into target/NN.png (00 is the image itself), unless that folder is already there."""
	if not os.path.isdir(target):
		first = base64.b64encode(open(image, "rb").read()).decode()
		log(name, "animating", os.path.basename(target))
		r = call("POST", "/animate-pixminimax", {"first_frame": {"type": "base64", "base64": first},
			"description": motion, "frame_count": frames, "no_background": True, "direction": direction,
			"drift_threshold": 0, "subject_description": subject})
		drawn = wait(r["background_job_id"])["last_response"]["images"]
		os.makedirs(target)
		for i, img in enumerate(drawn):
			open(os.path.join(target, "%02d.png" % i), "wb").write(decode(img))


def check_locked(name, spec):
	"""Stops if a locked image is missing or changed: everything else of that character is made from it."""
	for image, digest in spec.get("locked", {}).items():
		path = os.path.join(OUT, name, image + ".png")
		if not os.path.exists(path) or hashlib.sha256(open(path, "rb").read()).hexdigest() != digest:
			raise SystemExit("%s is locked but missing or changed. Get it back with: git restore %s" % (path, path))


def outfit_image(outfit, image):
	"""An outfit's picture as `draw` takes it: an edit of a locked one, saying what's different and what isn't."""
	def info(spec):
		worn = spec["outfits"][outfit]
		change = worn["change"] if isinstance(worn["change"], str) else worn["change"][image]
		seed = worn["seed"] if isinstance(worn["seed"], int) else worn["seed"][image]
		return {"style": "%s", "description": change + " " + spec["outfit_keep"], "seed": seed}
	return info


def generate_outfits(name, spec, animated):
	"""Draws each outfit as edits of the locked images in `outfit_from` (outfits/<outfit>/<image>.png, 1 generation each), then, if
	`animated`, its animations. Without it the pictures can be looked at first."""
	def dress(item):
		outfit, image = item
		path = os.path.join(OUT, name, "outfits", outfit, image + ".png")
		if not os.path.exists(path):
			os.makedirs(os.path.dirname(path), exist_ok=True)
			log(name, "dressing", outfit, image)
			info = outfit_image(outfit, image)(spec)
			data = draw(spec, dict(info, edit_of="%s/%s" % (name, image)), info["seed"]) # before opening the file, as above
			open(path, "wb").write(data)
	def move(item):
		outfit, anim = item
		image, motion, frames = spec["anims"][anim]
		folder = os.path.join(OUT, name, "outfits", outfit)
		animate(name, os.path.join(folder, image + ".png"), os.path.join(folder, anim), motion, frames,
			spec["outfits"][outfit]["subject"], spec.get("direction", "south"))
	outfits = spec.get("outfits", {})
	with ThreadPoolExecutor(6) as pool:
		list(pool.map(dress, [(o, i) for o in outfits for i in spec["outfit_from"]]))
		if animated:
			list(pool.map(move, [(o, a) for o in outfits for a in spec["anims"]]))


def redo_anims(name):
	"""Deletes a character's animations, on PixelLab and here, so the next run draws them again."""
	folder = os.path.join(OUT, name)
	job_path = os.path.join(folder, "job.json")
	job = json.load(open(job_path))
	for anim in call("GET", "/characters/" + job["character_id"]).get("animations", []):
		call("DELETE", "/characters/%s/animations/%s" % (job["character_id"], anim["animation_group_id"]))
	for key in [k for k in job if k.startswith("anim_")] + ["exported"]:
		job.pop(key, None)
	json.dump(job, open(job_path, "w"), indent=1, sort_keys=True)
	shutil.rmtree(os.path.join(folder, "Idle", "animations"), ignore_errors=True)


def main():
	specs = {k: v for k, v in json.load(open(os.path.join(HERE, "characters.json"))).items() if not k.startswith("_")}
	props = {k: v for k, v in json.load(open(os.path.join(HERE, "props.json"))).items() if not k.startswith("_")}
	args = [a for a in sys.argv[1:] if not a.startswith("--")]
	images = {k: v for k, v in json.load(open(os.path.join(HERE, "images.json"))).items() if not k.startswith("_")}
	if "--left" in sys.argv:
		print(call("GET", "/balance")["subscription"]["generations"])
		return
	if "--refine" in sys.argv:
		words = ""
		if "--words" in sys.argv:
			at = sys.argv.index("--words") + 1
			words = "".join(sys.argv[at:at + 1])
			args = [a for i, a in enumerate(sys.argv) if i not in (0, at) and not a.startswith("--")]
		if len(args) < 2 or not all(a.isdigit() for a in args[1:]): # before anything is drawn: a stray word would cost a generation
			sys.exit('--refine NAME SEED [SEED ...] [--words "WHAT IT IS"]: every seed is a number, and the words go in quotes')
		refine(args[0], args[1:], words)
		return
	if "--tries" in sys.argv:
		tries(images, args[0], args[1], args[2:])
		return
	if "--sheet" in sys.argv:
		sheet(args[0], "--fours" in sys.argv)
		return
	if "--pick" in sys.argv:
		pick(*args)
		return
	names = args or list(specs) + list(props) + list(images)
	if "--portraits" in sys.argv:
		for name in [n for n in names if n in images]:
			check_locked(name, images[name])
			generate_outfits(name, images[name], False)
		return
	if "--redo-anims" in sys.argv:
		for name in names:
			redo_anims(name)
	for name in [n for n in names if n in props]:
		generate_prop(name, props[name])
	for name in [n for n in names if n in images]:
		check_locked(name, images[name])
		generate_images(name, images[name])
		generate_outfits(name, images[name], True)
	for name in [n for n in names if n in specs]:
		job_path = os.path.join(OUT, name, "job.json")
		if os.path.exists(job_path) and json.load(open(job_path)).get("exported"):
			continue
		generate(name, specs[name])
	log("generations left:", json.dumps(call("GET", "/balance"))[:200])


if __name__ == "__main__":
	main()
