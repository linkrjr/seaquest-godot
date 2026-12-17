// Click-to-play loader for the Godot web export that lives under game/.
// Nothing under game/ is requested until the visitor clicks Play.
(function () {
  "use strict";

  var GAME_DIR = "game/";
  var frame = document.getElementById("frame");
  var canvas = document.getElementById("canvas");
  var playBtn = document.getElementById("play");
  var retryBtn = document.getElementById("retry");
  var bar = document.getElementById("bar");
  var fill = document.getElementById("fill");
  var label = document.getElementById("ld-label");
  var pctEl = document.getElementById("ld-pct");
  var sub = document.getElementById("ld-sub");
  var errText = document.getElementById("err-text");
  var errDetail = document.getElementById("err-detail");
  var live = document.getElementById("live");

  var busy = false;
  var scriptLoaded = false;
  var lastAnnounced = -1;

  function setState(state) {
    frame.dataset.state = state;
  }

  function announce(text) {
    live.textContent = text;
  }

  // ---- progress ----

  function showDeterminate(pct) {
    bar.removeAttribute("data-indeterminate");
    bar.removeAttribute("aria-valuetext");
    bar.setAttribute("aria-valuenow", String(pct));
    fill.style.width = pct + "%";
    label.textContent = "Loading";
    pctEl.textContent = pct + "%";
    sub.textContent = "Downloading game files";
    var step = Math.floor(pct / 10) * 10;
    if (step !== lastAnnounced) {
      lastAnnounced = step;
      announce("Loading " + step + " percent");
    }
  }

  function showStarting() {
    bar.setAttribute("data-indeterminate", "");
    bar.removeAttribute("aria-valuenow");
    bar.setAttribute("aria-valuetext", "Starting");
    label.textContent = "Starting";
    pctEl.textContent = "";
    sub.textContent = "Starting the game";
    if (lastAnnounced !== 101) {
      lastAnnounced = 101;
      announce("Starting the game");
    }
  }

  function onProgress(current, total) {
    if (total > 0 && current >= 0) {
      var pct = Math.min(100, Math.floor((current / total) * 100));
      if (pct >= 100) {
        showStarting();
      } else {
        showDeterminate(pct);
      }
    } else {
      showStarting();
    }
  }

  // ---- errors ----

  function showError(kind, detail) {
    busy = false;
    frame.dataset.error = kind;
    errText.textContent = "";
    if (kind === "webgl") {
      var b = document.createElement("b");
      b.textContent = "This browser doesn't support WebGL";
      errText.appendChild(b);
      errText.appendChild(document.createTextNode(", which the game needs."));
      var more = document.createElement("span");
      more.className = "long";
      more.textContent = " Try a recent Chrome, Firefox, Safari or Edge, or play the desktop version.";
      errText.appendChild(more);
      errDetail.textContent = "";
    } else {
      errText.textContent = "The download didn't finish. Check your connection and try again.";
      errDetail.textContent = detail ? "Details: " + detail : "";
    }
    setState("error");
    var focusTarget = kind === "webgl" ? frame.querySelector(".ov-error .lnk") : retryBtn;
    if (focusTarget) {
      focusTarget.focus({ preventScroll: true });
    }
  }

  function hasWebGL() {
    try {
      var probe = document.createElement("canvas");
      return !!(probe.getContext("webgl2") || probe.getContext("webgl"));
    } catch (e) {
      return false;
    }
  }

  // ---- loading the engine ----

  function loadScript(src) {
    return new Promise(function (resolve, reject) {
      var s = document.createElement("script");
      s.src = src;
      s.onload = function () { resolve(); };
      s.onerror = function () { reject(new Error("failed to load " + src)); };
      document.head.appendChild(s);
    });
  }

  // The export's own index.html carries the generated engine config
  // (file sizes, pool sizes, ...). Read it instead of duplicating it here.
  function readConfig() {
    return fetch(GAME_DIR + "index.html").then(function (res) {
      if (!res.ok) {
        throw new Error("failed to fetch " + GAME_DIR + "index.html (HTTP " + res.status + ")");
      }
      return res.text();
    }).then(function (html) {
      var cfg = /const\s+GODOT_CONFIG\s*=\s*(\{.*?\});/.exec(html);
      var threads = /const\s+GODOT_THREADS_ENABLED\s*=\s*(true|false)/.exec(html);
      if (!cfg) {
        throw new Error("engine config not found");
      }
      return { config: JSON.parse(cfg[1]), threads: !!threads && threads[1] === "true" };
    });
  }

  function start() {
    if (busy) { return; }
    busy = true;
    lastAnnounced = -1;
    frame.removeAttribute("data-error");

    if (!hasWebGL()) {
      showError("webgl");
      return;
    }

    showDeterminate(0);
    setState("loading");

    readConfig().then(function (info) {
      return (scriptLoaded ? Promise.resolve() : loadScript(GAME_DIR + "index.js").then(function () {
        scriptLoaded = true;
      })).then(function () {
        var missing = window.Engine.getMissingFeatures({ threads: info.threads });
        if (missing.length) {
          var err = new Error("missing browser features: " + missing.join(", "));
          err.missing = missing;
          throw err;
        }
        var config = info.config;
        config.executable = GAME_DIR + config.executable;
        // The size table is keyed by file name; the engine looks files up by path.
        var sizes = {};
        Object.keys(config.fileSizes || {}).forEach(function (name) {
          sizes[GAME_DIR + name] = config.fileSizes[name];
        });
        config.fileSizes = sizes;
        config.canvas = canvas;
        // Keep the canvas at the project size; CSS scales it to the frame.
        config.canvasResizePolicy = 1;
        config.onProgress = onProgress;
        return new window.Engine(config).startGame(config);
      });
    }).then(function () {
      busy = false;
      setState("running");
      canvas.setAttribute("tabindex", "0");
      announce("Game started");
      canvas.focus({ preventScroll: true });
    }).catch(function (err) {
      console.error(err);
      var msg = err && err.message ? err.message : String(err);
      if (err && err.missing && /webgl/i.test(msg)) {
        showError("webgl");
      } else {
        showError("download", msg);
      }
    });
  }

  playBtn.addEventListener("click", start);

  // The engine cannot be re-initialised after a failed start, so "Try again"
  // reloads the page and starts the game as soon as it is back.
  var RETRY_KEY = "seaquest-autoplay";
  retryBtn.addEventListener("click", function () {
    try { sessionStorage.setItem(RETRY_KEY, "1"); } catch (e) { /* storage blocked: reload and click Play */ }
    window.location.reload();
  });
  try {
    if (sessionStorage.getItem(RETRY_KEY)) {
      sessionStorage.removeItem(RETRY_KEY);
      start();
    }
  } catch (e) { /* storage blocked */ }

  // ---- keyboard focus ----

  // Clicking anywhere in the frame while the game runs gives it focus.
  frame.addEventListener("click", function () {
    if (frame.dataset.state === "running") {
      canvas.focus({ preventScroll: true });
    }
  });

  // Arrow keys and Space belong to the game only while the canvas has focus.
  var SCROLL_KEYS = { ArrowUp: 1, ArrowDown: 1, ArrowLeft: 1, ArrowRight: 1, " ": 1, Spacebar: 1 };
  document.addEventListener("keydown", function (e) {
    if (document.activeElement === canvas && SCROLL_KEYS[e.key]) {
      e.preventDefault();
    }
  });
})();
