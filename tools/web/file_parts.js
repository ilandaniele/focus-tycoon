(function () {
	const CONTENT_TYPES = { "index.wasm": "application/wasm", "index.pck": "application/octet-stream" };
	const originalFetch = window.fetch.bind(window);

	async function fetchJoined(file, init) {
		const manifest = await (await originalFetch(`${file}.parts.json`, init)).json();
		const responses = await Promise.all(manifest.parts.map((part) => originalFetch(part, init)));
		if (responses.some((response) => !response.ok)) {
			return new Response(null, { status: 502, statusText: `${file} part missing` });
		}
		const blobs = await Promise.all(responses.map((response) => response.blob()));
		return new Response(new Blob(blobs), {
			headers: { "Content-Type": CONTENT_TYPES[file], "Content-Length": String(manifest.size) },
		});
	}

	window.fetch = function (input, init) {
		const url = typeof input === "string" ? input : input.url;
		const file = url.split("?")[0].split("/").pop();
		return file in CONTENT_TYPES ? fetchJoined(file, init) : originalFetch(input, init);
	};
})();
