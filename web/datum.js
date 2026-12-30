// The mark for this week, the keys and the player.

const byId = (id) => document.getElementById(id);

// ---------------------------------------------------------------- this week

const today = new Date();
for (const card of document.querySelectorAll("[data-monday]")) {
  const [year, month, day] = card.dataset.monday.split("-").map(Number);
  const start = new Date(year, month - 1, day);
  const end = new Date(year, month - 1, day + 7);
  if (today >= start && today < end) {
    card.classList.add("card--now");
    byId("now").href = card.getAttribute("href");
    byId("now").textContent = "Open this week";
  }
}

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
  const line = document.querySelector(".playhead");
  const shapes = [...document.querySelectorAll(".shapes > li")];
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

  function show(index) {
    current = index;
    shapes.forEach((shape, i) =>
      shape.classList.toggle("shape--now", i === chords[index]?.shape),
    );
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
    play.textContent = "Stop";
    draw();
  }

  function stop() {
    clearInterval(timer);
    cancelAnimationFrame(frame);
    audio.close();
    audio = undefined;
    line.hidden = true;
    play.textContent = "Play";
    show(-1);
  }

  byId("player").hidden = false;
  play.addEventListener("click", () => (audio ? stop() : start()));
  tempo.addEventListener(
    "input",
    () => (tempo.nextElementSibling.value = tempo.value),
  );
}
