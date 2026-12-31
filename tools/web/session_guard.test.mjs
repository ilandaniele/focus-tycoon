import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { beforeEach, test } from "node:test";
import vm from "node:vm";

const source = readFileSync(new URL("./session_guard.js", import.meta.url), "utf8");
const START = 1_000_000;
let page;

function openPage(permission = "granted") {
	page = { time: START, notices: [], closed: 0, worker: null, detector: null };
	const document = { title: "Focus Tycoon", hidden: false, hasFocus: () => !document.hidden };
	class IdleDetector {
		static requestPermission = async () => permission;
		constructor() {
			this.userState = "active";
			this.screenState = "unlocked";
			page.detector = this;
		}
		addEventListener(_name, listener) {
			this.change = (state) => {
				this.userState = state;
				listener();
			};
		}
		async start() {}
	}
	class Notification {
		static permission = permission;
		constructor(title) {
			page.notices.push(title);
		}
		close() {
			page.closed++;
		}
	}
	class Worker {
		constructor() {
			page.worker = this;
		}
	}
	const window = { IdleDetector, Notification };
	const navigator = { permissions: { query: async () => ({ state: permission }) } };
	const clock = { now: () => page.time * 1000 };
	vm.runInNewContext(source, { window, document, navigator, IdleDetector, Notification, Worker, Blob, Date: clock, URL: { createObjectURL: () => "" } });
	page.document = document;
	page.guard = window.sessionGuard;
}

function start(minutes = 25, pauses = true) {
	const windows = [[START, START + minutes * 60]];
	page.guard.watch(JSON.stringify({ windows, pauses, grace_s: 8, texts: { running: "Focus", paused: "Paused", paused_body: "", resting: "Break" } }));
}

function pass(seconds) {
	for (let second = 0; second < seconds; second++) {
		page.time++;
		page.worker.onmessage();
	}
}

beforeEach(async () => {
	openPage();
	await new Promise(setImmediate);
});

test("a minimized page with nobody at the computer keeps running", () => {
	start();
	page.document.hidden = true;
	page.detector.userState = "idle";
	pass(600);
	assert.equal(page.guard.leftAt(), 0);
	assert.equal(page.document.title, "15 min · Focus");
});

test("working on something else pauses from the moment it began", () => {
	start();
	pass(300);
	page.document.hidden = true;
	pass(9);
	assert.equal(page.guard.leftAt(), START + 301);
	assert.deepEqual(page.notices, ["Paused"]);
	page.guard.clearLeft();
	assert.equal(page.document.title, "Focus Tycoon");
});

test("a short look at another window changes nothing", () => {
	start();
	page.document.hidden = true;
	pass(6);
	page.document.hidden = false;
	pass(5);
	page.document.hidden = true;
	pass(6);
	assert.equal(page.guard.leftAt(), 0);
});

test("minimizing and walking away takes the pause back", () => {
	start();
	pass(300);
	page.document.hidden = true;
	pass(62);
	assert.equal(page.guard.leftAt(), START + 301);
	page.detector.change("idle");
	assert.equal(page.guard.leftAt(), 0);
	assert.equal(page.closed, 1);
	pass(600);
	assert.equal(page.guard.leftAt(), 0);
	page.detector.change("active");
	pass(9);
	assert.equal(page.guard.leftAt(), START + 962);
});

test("resting after working on something else keeps the pause", () => {
	start();
	page.document.hidden = true;
	pass(200);
	page.detector.change("idle");
	assert.equal(page.guard.leftAt(), START + 1);
});

test("the setting and the end of the session stop the watch", () => {
	start(25, false);
	page.document.hidden = true;
	pass(300);
	assert.equal(page.guard.leftAt(), 0);
	page.guard.stop();
	start(1);
	page.document.hidden = false;
	pass(80);
	assert.equal(page.guard.leftAt(), 0);
});

test("without the permission time keeps running", async () => {
	openPage("denied");
	await new Promise(setImmediate);
	start();
	page.document.hidden = true;
	pass(300);
	assert.equal(page.guard.hasPermission(), false);
	assert.equal(page.guard.leftAt(), 0);
});
