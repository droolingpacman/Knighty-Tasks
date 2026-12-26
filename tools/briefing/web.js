// The copy button under a briefing's prompt.
{
	const button = document.getElementById('copy');
	button?.addEventListener('click', async () => {
		const text = document.querySelector('.scroll p');
		try {
			await navigator.clipboard.writeText(text.textContent.trim());
			button.textContent = 'Copied';
		} catch {
			getSelection().selectAllChildren(text);
			button.textContent = 'Selected. Copy it from here';
		}
	});
}
