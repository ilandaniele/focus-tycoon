import { copyFileSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const PART_BYTES = 20 * 1024 * 1024;
const LARGE_FILES = ["index.wasm", "index.pck"];
const PAGE_SCRIPTS = ["file_parts.js", "session_guard.js"];
const buildDir = process.argv[2] ?? "build/web";

function split(file) {
	const path = join(buildDir, file);
	const content = readFileSync(path);
	const [name, extension] = file.split(".");
	const isOldPart = new RegExp(`^${name}\\.part\\d+\\.${extension}$`);
	readdirSync(buildDir).filter((entry) => isOldPart.test(entry)).forEach((entry) => rmSync(join(buildDir, entry)));
	const parts = [];
	for (let offset = 0; offset < content.length; offset += PART_BYTES) {
		const part = `${name}.part${parts.length}.${extension}`;
		writeFileSync(join(buildDir, part), content.subarray(offset, offset + PART_BYTES));
		parts.push(part);
	}
	writeFileSync(join(buildDir, `${file}.parts.json`), JSON.stringify({ size: content.length, parts }));
	rmSync(path);
	console.log(`${file} split into ${parts.length} parts`);
}

LARGE_FILES.forEach(split);
const toolsDir = dirname(fileURLToPath(import.meta.url));
PAGE_SCRIPTS.forEach((script) => copyFileSync(join(toolsDir, script), join(buildDir, script)));
