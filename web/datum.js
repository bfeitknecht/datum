// The field of characters, the eyes of the voices, the player and the keys.

const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
const byId = (id) => document.getElementById(id);
const pointer = { x: -1, y: -1 };
let beatPulse = 0;

// ---------------------------------------------------------------- this week

const today = new Date();
for (const card of document.querySelectorAll("[data-monday]")) {
  const [year, month, day] = card.dataset.monday.split("-").map(Number);
  const start = new Date(year, month - 1, day);
  const end = new Date(year, month - 1, day + 7);
  if (today >= start && today < end) {
    card.classList.add("card--now");
    byId("now").href = card.getAttribute("href");
    byId("now").textContent = "open this week";
  }
}

// On a phone the status line is wider than the screen
const here = document.querySelector(".status__weeks [aria-current]");
if (here)
  here.parentElement.scrollLeft =
    here.offsetLeft - here.parentElement.clientWidth / 2;

// ---------------------------------------------------------------- the field, the same waves as in book/theme.typ

const marks = "   .·:+×#";

function setUpField(stage) {
  const canvas = stage.querySelector(".field");
  const pen = canvas.getContext("2d");
  const seed = Number(stage.dataset.field);
  const [cell, line] = [8, 14];
  let visible = false;
  let last = 0;

  function draw(time) {
    const { width, height, left, top } = canvas.getBoundingClientRect();
    const scale = devicePixelRatio;
    if (
      canvas.width !== Math.round(width * scale) ||
      canvas.height !== Math.round(height * scale)
    ) {
      canvas.width = Math.round(width * scale);
      canvas.height = Math.round(height * scale);
    }
    pen.setTransform(scale, 0, 0, scale, 0, 0);
    pen.clearRect(0, 0, width, height);
    pen.font = `${cell / 0.6}px CommitMono, monospace`;
    pen.fillStyle = "rgb(16 17 20 / 50%)";
    const [columns, rows] = [Math.ceil(width / cell), Math.ceil(height / line)];
    const points = [0, 1, 2].map((i) => ({
      x: (columns * ((seed * (37 + 11 * i) + 53 * i) % 100)) / 100,
      y: ((rows * ((seed * (59 + 7 * i) + 31 * i) % 100)) / 100) * 1.74,
      size: 5 + ((seed + 2 * i) % 4),
    }));
    const [px, py] = [
      (pointer.x - left) / cell,
      ((pointer.y - top) / line) * 1.74,
    ];
    const near = px > 0 && py > 0 && px < columns && py < rows * 1.74;
    const phase = time / 1400;
    for (let row = 0; row < rows; row++) {
      let text = "";
      for (let column = 0; column < columns; column++) {
        let sum = beatPulse;
        for (const p of points)
          sum += Math.sin(
            Math.hypot(column - p.x, row * 1.74 - p.y) / p.size - phase,
          );
        if (near) {
          const distance = Math.hypot(column - px, row * 1.74 - py);
          sum +=
            1.6 * Math.sin(distance / 2 - phase * 4) * Math.exp(-distance / 12);
        }
        text +=
          marks[
            Math.min(
              Math.max(Math.floor(((sum + 3) / 6) * marks.length), 0),
              marks.length - 1,
            )
          ];
      }
      pen.fillText(text, 0, (row + 0.75) * line);
    }
  }

  function loop(time) {
    if (!visible) return;
    // Twelve pictures in a second, like a slow terminal
    if (time - last > 83) {
      last = time;
      draw(time);
      beatPulse *= 0.7;
    }
    requestAnimationFrame(loop);
  }

  document.fonts.load("14px CommitMono").then(() => {
    draw(0);
    if (calm) {
      new ResizeObserver(() => draw(0)).observe(canvas);
      return;
    }
    new IntersectionObserver(([entry]) => {
      const before = visible;
      visible = entry.isIntersecting;
      if (visible && !before) requestAnimationFrame(loop);
    }).observe(stage);
  });
}
document.querySelectorAll("[data-field]").forEach(setUpField);

// ---------------------------------------------------------------- the eyes look at the pointer

const awake = new Set();
const watcher = new IntersectionObserver((entries) => {
  for (const { target, isIntersecting } of entries)
    awake[isIntersecting ? "add" : "delete"](target);
});
document
  .querySelectorAll(".head:not(.head--asleep) .eye")
  .forEach((eye) => watcher.observe(eye));

let looking = false;
addEventListener("pointermove", (event) => {
  [pointer.x, pointer.y] = [event.clientX, event.clientY];
  if (looking) return;
  looking = true;
  requestAnimationFrame(() => {
    looking = false;
    const boxes = [...awake].map((eye) => [eye, eye.getBoundingClientRect()]);
    for (const [eye, box] of boxes) {
      const angle = Math.atan2(
        pointer.y - box.y - box.height / 2,
        pointer.x - box.x - box.width / 2,
      );
      eye.style.setProperty("--look-x", Math.cos(angle).toFixed(2));
      eye.style.setProperty("--look-y", Math.sin(angle).toFixed(2));
    }
  });
});

// ---------------------------------------------------------------- the keys, as in vi

addEventListener("keydown", (event) => {
  if (event.ctrlKey || event.metaKey || event.altKey) return;
  if (
    event.target.closest("input, button, a") &&
    event.key !== "h" &&
    event.key !== "l"
  )
    return;
  const target = {
    h: "previous",
    ArrowLeft: "previous",
    l: "next",
    ArrowRight: "next",
    " ": "play",
  }[event.key];
  if (!target || !byId(target)) return;
  event.preventDefault();
  byId(target).click();
});

// ---------------------------------------------------------------- the player

if (byId("music")) setUpPlayer(JSON.parse(byId("music").textContent));

function setUpPlayer({ meter, chords }) {
  const [play, tempo, bass, click] = ["play", "tempo", "bass", "click"].map(
    byId,
  );
  const line = document.querySelector(".stage__now");
  const voices = [...document.querySelectorAll(".stage .voice")];
  const shapes = [...document.querySelectorAll(".shape")];
  const total = chords.reduce((sum, chord) => sum + chord.beats, 0);
  let audio, output, timer, frame, next, beat, queue, current;

  // A soft electric piano, two sine waves, the second one short
  function tone(midi, at, seconds, volume) {
    const frequency = 440 * 2 ** ((midi - 69) / 12);
    for (const [ratio, level, length] of [
      [1, volume, seconds],
      [4, volume / 5, Math.min(seconds, 0.35)],
    ]) {
      const wave = new OscillatorNode(audio, { frequency: frequency * ratio });
      const gain = new GainNode(audio, { gain: 0 });
      gain.gain.setValueAtTime(0, at);
      gain.gain.linearRampToValueAtTime(level, at + 0.008);
      gain.gain.exponentialRampToValueAtTime(level / 6, at + length * 0.9);
      gain.gain.linearRampToValueAtTime(0, at + length);
      wave.connect(gain).connect(output);
      wave.start(at);
      wave.stop(at + length);
    }
  }

  // Schedule all beats of the next moment. The audio clock keeps the time, the timer only looks ahead.
  function schedule() {
    while (next < audio.currentTime + 0.15) {
      const length = 60 / tempo.value;
      const chord = chords.find((c) => c.start === beat);
      if (chord) {
        const seconds = chord.beats * length;
        for (const midi of chord.notes) tone(midi, next, seconds, 0.14);
        if (bass.checked && chord.bass !== null)
          tone(chord.bass, next, seconds, 0.24);
      }
      if (click.checked) tone(beat % meter ? 96 : 103, next, 0.04, 0.12);
      queue.push({ at: next, beat, length });
      next += length;
      beat = (beat + 1) % total;
    }
  }

  // The voices that move to this chord hop.
  function show(index) {
    current = index;
    beatPulse = 1.5;
    shapes.forEach((shape, i) =>
      shape.classList.toggle("shape--now", i === chords[index]?.shape),
    );
    if (calm || !chords[index]) return;
    for (const voice of voices) {
      if (voice.dataset.moves[index] === "0") continue;
      voice.animate(
        { translate: ["0 0", "0 -10px", "0 0"] },
        { duration: 260, easing: "ease-out" },
      );
    }
  }

  function draw() {
    while (queue.length > 1 && queue[1].at <= audio.currentTime) queue.shift();
    if (queue.length) {
      const [now] = queue;
      const part = Math.min(
        Math.max((audio.currentTime - now.at) / now.length, 0),
        1,
      );
      line.style.setProperty("--at", (now.beat + part) / total);
      const index = chords.findLastIndex((c) => c.start <= now.beat);
      if (index !== current) show(index);
    }
    frame = requestAnimationFrame(draw);
  }

  async function start() {
    audio = new AudioContext();
    output = new DynamicsCompressorNode(audio);
    output.connect(audio.destination);
    await audio.resume();
    [next, beat, queue] = [audio.currentTime + 0.05, 0, []];
    schedule();
    timer = setInterval(schedule, 40);
    line.hidden = false;
    play.textContent = "stop";
    draw();
  }

  function stop() {
    clearInterval(timer);
    cancelAnimationFrame(frame);
    audio.close();
    audio = undefined;
    line.hidden = true;
    play.textContent = "play";
    show(-1);
  }

  byId("player").hidden = false;
  play.addEventListener("click", () => (audio ? stop() : start()));
  tempo.addEventListener(
    "input",
    () => (tempo.nextElementSibling.value = tempo.value),
  );
}
