// Takes the project map's pictures for build.py: node look.js FOLDER. Fails on a script error or if anything is wider than the screen.
const { chromium } = require("playwright");
(async () => {
	const out = process.argv[2], browser = await chromium.launch();
	let bad = false;
	for (const [name, width, parts] of [["wide", 1200, 2], ["phone", 390, 3], ["small", 360, 0]]) {
		const page = await browser.newPage({ viewport: { width, height: 900 } });
		page.on("pageerror", (e) => { bad = true; console.error(`${name}: ${e.message}`); });
		await page.goto(`file://${out}/index.html`);
		await page.evaluate(() => document.fonts.ready);
		const [wide, tall] = await page.evaluate(() => [document.documentElement.scrollWidth, document.body.scrollHeight]);
		if (wide > width) { bad = true; console.error(`${name}: ${wide} px wide on a ${width} px screen`); }
		for (let n = 0; n < parts; n++)
			await page.screenshot({ path: `${out}/${name}_${n + 1}.png`, fullPage: true, clip: { x: 0, y: Math.floor((n * tall) / parts), width, height: Math.ceil(tall / parts) } });
	}
	await browser.close();
	process.exit(bad ? 1 : 0);
})();
