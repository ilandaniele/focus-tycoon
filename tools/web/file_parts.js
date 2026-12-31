(function () {
	const CONTENT_TYPES = { "index.wasm": "application/wasm", "index.pck": "application/octet-stream" };
	const originalFetch = window.fetch.bind(window);

	function download(response) {
		const reader = response.body.getReader();
		const chunks = [];
		let finished = false;
		let failure = null;
		let wake = () => {};

		(async () => {
			try {
				for (let step = await reader.read(); !step.done; step = await reader.read()) {
					chunks.push(step.value);
					wake();
				}
			} catch (error) {
				failure = error;
			}
			finished = true;
			wake();
		})();

		return async function next() {
			while (chunks.length === 0 && !finished) {
				await new Promise((resolve) => { wake = resolve; });
			}
			if (chunks.length === 0 && failure) {
				throw failure;
			}
			return chunks.shift();
		};
	}

	// All parts download at once, but reach the engine in order and as they arrive, so its progress bar moves.
	function joined(responses) {
		const parts = responses.map(download);
		return new ReadableStream({
			async pull(controller) {
				while (parts.length > 0) {
					const chunk = await parts[0]();
					if (chunk) {
						controller.enqueue(chunk);
						return;
					}
					parts.shift();
				}
				controller.close();
			},
		});
	}

	async function fetchJoined(file, init) {
		const manifest = await (await originalFetch(`${file}.parts.json`, init)).json();
		const responses = await Promise.all(manifest.parts.map((part) => originalFetch(part, init)));
		if (responses.some((response) => !response.ok)) {
			return new Response(null, { status: 502, statusText: `${file} part missing` });
		}
		return new Response(joined(responses), {
			headers: { "Content-Type": CONTENT_TYPES[file], "Content-Length": String(manifest.size) },
		});
	}

	window.fetch = function (input, init) {
		const url = typeof input === "string" ? input : input.url;
		const file = url.split("?")[0].split("/").pop();
		return file in CONTENT_TYPES ? fetchJoined(file, init) : originalFetch(input, init);
	};
})();
