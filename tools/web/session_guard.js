// The browser cannot say which program is open. It can say whether this page is in use and whether
// the person is active on the computer: active somewhere else for long enough means the timer stops.
window.sessionGuard = (() => {
	const IDLE_THRESHOLD_S = 60;
	const NOTIFICATION_TAG = "focus-tycoon-session";
	const pageTitle = document.title;
	let plan = null;
	let leftAt = 0;
	let busySince = 0;
	let alert = null;
	let granted = false;
	let detector = null;

	const now = () => Math.floor(Date.now() / 1000);
	const isSupported = () => "IdleDetector" in window;
	const isElsewhere = () => document.hidden || !document.hasFocus();
	const isPersonActive = () => detector?.userState === "active" && detector.screenState === "unlocked";

	async function requestPermission() {
		granted = (await IdleDetector.requestPermission()) === "granted";
		if ("Notification" in window && Notification.permission === "default") await Notification.requestPermission();
		startDetector();
	}

	async function readPermission() {
		try {
			granted = (await navigator.permissions.query({ name: "idle-detection" })).state === "granted";
			startDetector();
		} catch {
			granted = false;
		}
	}

	async function startDetector() {
		if (!granted || !plan || detector) return;
		detector = new IdleDetector();
		detector.addEventListener("change", onPersonChange);
		try {
			await detector.start({ threshold: IDLE_THRESHOLD_S * 1000 });
		} catch {
			detector = null;
		}
	}

	function check() {
		if (!plan) return;
		const time = now();
		const running = plan.windows.find(([start, end]) => time >= start && time < end);
		showStatus(running);
		if (!running || leftAt || !plan.pauses || !isElsewhere() || !isPersonActive()) {
			busySince = 0;
			return;
		}
		busySince = busySince || time;
		if (time - busySince >= plan.grace_s) pause();
	}

	// The browser takes a minute to notice that nobody is there. If the last touch was the one that
	// minimized the page, the person walked away and the pause was a mistake: take it back.
	function onPersonChange() {
		const lastTouch = now() - IDLE_THRESHOLD_S;
		if (plan && leftAt && isElsewhere() && !isPersonActive() && lastTouch <= leftAt + plan.grace_s) {
			clearLeft();
		}
		check();
	}

	function pause() {
		leftAt = busySince;
		showStatus();
		if (!("Notification" in window) || Notification.permission !== "granted") return;
		alert = new Notification(plan.texts.paused, {
			body: plan.texts.paused_body,
			icon: "index.icon.png",
			tag: NOTIFICATION_TAG,
			requireInteraction: true,
		});
		alert.onclick = () => {
			window.focus();
			alert?.close();
		};
	}

	function showStatus(running) {
		if (leftAt) {
			document.title = `⏸ ${plan.texts.paused}`;
		} else if (running) {
			const minutes = Math.ceil((running[1] - now()) / 60);
			document.title = `${minutes} min · ${plan.texts.running}`;
		} else {
			document.title = plan && plan.windows.some(([start]) => start > now()) ? plan.texts.resting : pageTitle;
		}
	}

	function watch(json) {
		plan = JSON.parse(json);
		startDetector();
		check();
	}

	function stop() {
		plan = null;
		busySince = 0;
		if (!leftAt) document.title = pageTitle;
	}

	function clearLeft() {
		alert?.close();
		alert = null;
		leftAt = 0;
		document.title = pageTitle;
	}

	// Timers of a hidden page slow down to one per minute; those of a worker do not.
	const clock = new Worker(URL.createObjectURL(new Blob(["setInterval(() => postMessage(0), 1000)"])));
	clock.onmessage = check;
	if (isSupported()) readPermission();

	return { isSupported, hasPermission: () => granted, requestPermission, watch, stop, leftAt: () => leftAt, clearLeft };
})();
