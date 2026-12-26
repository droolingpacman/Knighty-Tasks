// Prints a briefing to a one-page PDF and checks that nothing is wider than a phone's screen. Run by build.py.
const { chromium } = require('playwright');
const WIDTH = 390, NARROW = 360;
const SPARE = 10; // Rounding would otherwise push out a last, empty page.
const WHOLE = 8; // 8 px are 6 pt, which is whole on Chromium's 1/300 inch grid too. Other heights end in a white line.

(async () => {
	const [plain, pdf, web] = process.argv.slice(2);
	const browser = await chromium.launch();
	const problems = [];
	const open = async (file, width) => {
		const page = await browser.newPage({ viewport: { width, height: 800 }, reducedMotion: 'reduce' });
		page.on('pageerror', e => problems.push(`${file}: ${e.message}`));
		await page.goto('file://' + require('path').resolve(file));
		await page.evaluate(() => document.fonts.ready);
		const wide = await page.evaluate(() => {
			const edge = document.body.getBoundingClientRect().right + 1;
			return [...document.querySelectorAll('body *')].filter(e => e.getBoundingClientRect().right > edge).map(e => e.outerHTML.slice(0, 80));
		});
		problems.push(...wide.map(e => `Wider than ${width} px: ${e}`));
		return page;
	};
	const page = await open(plain, WIDTH);
	await open(web, NARROW);
	await page.emulateMedia({ media: 'screen' });
	const height = await page.evaluate(() => Math.ceil(document.body.getBoundingClientRect().height));
	await page.pdf({ path: pdf, width: WIDTH + 'px', height: Math.ceil((height + SPARE) / WHOLE) * WHOLE + 'px', printBackground: true });
	await browser.close();
	if (problems.length) {
		console.error(problems.join('\n'));
		process.exit(1);
	}
})();
