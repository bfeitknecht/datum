/* datum/web/reader.js — the interactive edition of the print book.
 *
 * No framework, no build step. It takes the page facsimiles that tools/build.py renders
 * from the same PDF that goes to the printer, and turns them into a flip book:
 *
 *   – arrow keys / swipe / click on the outer thirds turn the page
 *   – the scrubber and the filmstrip jump anywhere
 *   – every spread is captioned from the book's own data (book/export.typ → data.json)
 *   – ?p=23 opens on a page, which is what the site's week links use
 *
 * The book is loaded lazily: each page image is only fetched when it is near the current
 * spread, so opening the reader costs one image, not seventy.
 */
(() => {
  const root = document.querySelector("[data-reader]");
  if (!root) return;

  // The book's own export, wrapped as a script so no fetch is needed.
  const book = window.DATUM || { weeks: [], pages: [] };
  const pages = book.pages || [];
  const weeks = book.weeks || [];

  const stage = root.querySelector("[data-reader-stage]");
  const scrub = root.querySelector("[data-reader-scrub]");
  const status = root.querySelector("[data-reader-page]");
  const caption = root.querySelector("[data-reader-caption]");
  const film = root.querySelector("[data-reader-film]");
  const prevBtn = root.querySelector("[data-reader-prev]");
  const nextBtn = root.querySelector("[data-reader-next]");

  if (!stage || !pages.length) return;

  const total = pages.length;
  const base = root.dataset.base || "pages/";
  const version = root.dataset.version || "";
  const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  // Structure of the book, so a page can say what it is.
  const FRONT = {
    1: { title: "Cover", note: "Five spot inks, and the title." },
    2: { title: "Title page" },
    3: { title: "How to read a week", note: "The eight parts of a week page." },
    4: { title: "The year", note: "January to June, a day to a cell." },
    5: { title: "The year", note: "July to December, a day to a cell." },
    6: {
      title: "The map",
      note: "Seven chapters, five inks, fifty-two weeks.",
    },
    7: {
      title: "The circle",
      note: "Twelve keys in fifths, and their roots on the staves.",
    },
  };

  // Chapter openers and week pages carry `folio` in the PDF. The site never needs to
  // guess: the book's own metadata is in data.json (week numbers + chapter starts), and
  // the pages before the first week are fixed by the apparatus.
  const FRONT_MATTER = 7; // cover, title, how-to-read, two planner pages, the map, the circle
  const openers = [];
  let lastCh = 0;
  weeks.forEach((w) => {
    if (w.chapter !== lastCh) openers.push(w);
    lastCh = w.chapter;
  });

  // The chapter tagline, so an opener can be captioned without a second fetch.
  const chapterTag = new Map();
  if (book.chapters)
    book.chapters.forEach((c) => chapterTag.set(c.n, c.subtitle));
  const tagOf = (n) => chapterTag.get(n) || "";

  // Walk the book in order: front matter, then for each chapter its opener and its weeks.
  const outline = [];
  for (let i = 0; i < FRONT_MATTER; i++) {
    outline.push({ kind: "front", ...(FRONT[i + 1] || { title: "" }) });
  }
  let prevChapter = 0;
  weeks.forEach((w) => {
    if (w.chapter !== prevChapter) {
      outline.push({
        kind: "chapter",
        chapter: w.chapter,
        title: w.chapterName,
        subtitle: tagOf(w.chapter),
        note: `Chapter ${String(w.chapter).padStart(2, "0")}`,
      });
      prevChapter = w.chapter;
    }
    outline.push({
      kind: "week",
      week: w,
      title: w.title,
      note: `Week ${String(w.n).padStart(2, "0")}`,
    });
  });

  const clamp = (n) => Math.max(0, Math.min(total - 1, n));

  function url(page) {
    const file = pages[page] || pages[0];
    return base + file + (version ? `?v=${version}` : "");
  }

  // A two-layer stage: one image visible, one for the incoming page, so the turn can be
  // animated without waiting for a network fetch first.
  const layers = [document.createElement("img"), document.createElement("img")];
  layers.forEach((img, i) => {
    img.alt = "";
    img.decoding = "async";
    img.loading = "eager";
    if (i === 1) img.style.opacity = "0";
    stage.append(img);
  });

  const preload = new Map();
  function preloadAround(page, radius = 4) {
    for (let i = page - radius; i <= page + radius; i++) {
      if (i < 0 || i >= total || preload.has(i)) continue;
      const img = new Image();
      img.src = url(i);
      preload.set(i, img);
    }
  }

  let current = 0;
  let front = 0; // index of the layer that is showing

  function describe(page) {
    const entry = outline[page] || null;
    if (!entry) return { title: "", note: "" };
    if (entry.kind === "week") {
      const w = entry.week;
      return {
        title: `Week ${String(w.n).padStart(2, "0")} · ${w.title}`,
        html: `<strong>Week ${String(w.n).padStart(2, "0")} · ${esc(w.title)}</strong> — ${esc(
          w.chapterName,
        )} · ${esc(w.subtitle)} <span class="faint">${esc(w.dates)}</span>`,
      };
    }
    if (entry.kind === "chapter") {
      return {
        title: `Chapter ${String(entry.chapter).padStart(2, "0")} · ${entry.title}`,
        html: `<strong>Chapter ${String(entry.chapter).padStart(2, "0")} · ${esc(entry.title)}</strong> — ${esc(
          entry.subtitle || "",
        )}`,
      };
    }
    return {
      title: entry.title,
      html: `<strong>${esc(entry.title)}</strong>${entry.note ? ` — ${esc(entry.note)}` : ""}`,
    };
  }

  function esc(s) {
    return String(s == null ? "" : s).replace(
      /[&<>"']/g,
      (c) =>
        ({
          "&": "&amp;",
          "<": "&lt;",
          ">": "&gt;",
          '"': "&quot;",
          "'": "&#39;",
        })[c],
    );
  }

  function paint(page, direction) {
    page = clamp(page);
    const shown = layers[front];
    const incoming = layers[1 - front];
    const dir = direction || (page >= current ? 1 : -1);

    incoming.src = url(page);
    incoming.style.opacity = "1";
    incoming.style.zIndex = "2";
    shown.style.zIndex = "1";

    const finish = () => {
      shown.style.opacity = "0";
      shown.style.zIndex = "0";
      incoming.style.zIndex = "1";
      front = 1 - front;
      incoming.classList.remove("turn-in-next", "turn-in-prev");
      shown.classList.remove("turn-out-next", "turn-out-prev");
    };

    if (!reduce && page !== current) {
      incoming.classList.remove("turn-in-next", "turn-in-prev");
      shown.classList.remove("turn-out-next", "turn-out-prev");
      // restart the animation
      void incoming.offsetWidth;
      incoming.classList.add(dir > 0 ? "turn-in-next" : "turn-in-prev");
      shown.classList.add(dir > 0 ? "turn-out-next" : "turn-out-prev");
      const done = () => {
        shown.removeEventListener("animationend", done);
        finish();
      };
      shown.addEventListener("animationend", done, { once: true });
      // A safety net: reduced-motion and animationend quirks should never wedge the reader.
      setTimeout(done, 700);
    } else {
      finish();
    }

    current = page;
    const d = describe(page);
    if (status) status.textContent = `${page + 1} / ${total}`;
    if (scrub) scrub.value = String(page);
    if (caption) caption.innerHTML = d.html || "";
    markFilm(page);
    preloadAround(page, 6);
    const entries = Array.from(film ? film.children : []);
    entries.forEach((b, i) =>
      b.setAttribute("aria-current", i === page ? "true" : "false"),
    );
    // Remember the page without polluting the history with every turn.
    const href = new URL(window.location.href);
    href.searchParams.set("p", String(page + 1));
    history.replaceState(null, "", href);
    if (prevBtn) prevBtn.disabled = page === 0;
    if (nextBtn) nextBtn.disabled = page === total - 1;
  }

  function markFilm(page) {
    if (!film) return;
    const active = film.children[page];
    if (active) {
      active.setAttribute("aria-current", "true");
      const r = active.getBoundingClientRect();
      const fr = film.getBoundingClientRect();
      if (r.left < fr.left || r.right > fr.right) {
        active.scrollIntoView({
          block: "nearest",
          inline: "center",
          behavior: reduce ? "auto" : "smooth",
        });
      }
    }
  }

  function go(delta) {
    paint(current + delta, delta);
  }

  // Filmstrip: thumbnails, only built once the reader is on screen.
  if (film) {
    const frag = document.createDocumentFragment();
    pages.forEach((p, i) => {
      const b = document.createElement("button");
      b.type = "button";
      b.setAttribute("aria-label", `Page ${i + 1}`);
      const img = document.createElement("img");
      img.src = base + p + (version ? `?v=${version}` : "");
      img.loading = "lazy";
      img.alt = "";
      b.append(img);
      b.addEventListener("click", () => paint(i, i >= current ? 1 : -1));
      frag.append(b);
    });
    film.append(frag);
  }

  if (scrub) {
    scrub.max = String(total - 1);
    scrub.addEventListener("input", () => paint(Number(scrub.value)));
  }

  prevBtn && prevBtn.addEventListener("click", () => go(-1));
  nextBtn && nextBtn.addEventListener("click", () => go(1));

  // Keyboard as in a PDF viewer.
  document.addEventListener("keydown", (e) => {
    if (e.target.matches("input, textarea, select")) return;
    switch (e.key) {
      case "ArrowRight":
      case "PageDown":
      case " ":
        e.preventDefault();
        go(1);
        break;
      case "ArrowLeft":
      case "PageUp":
        e.preventDefault();
        go(-1);
        break;
      case "Home":
        paint(0, -1);
        break;
      case "End":
        paint(total - 1, 1);
        break;
      default:
        break;
    }
  });

  // Click the outer thirds of a spread to turn, as on a paper book.
  stage.addEventListener("click", (e) => {
    const r = stage.getBoundingClientRect();
    const x = (e.clientX - r.left) / r.width;
    if (x < 0.34) go(-1);
    else if (x > 0.66) go(1);
  });

  // Swipe.
  let start = null;
  stage.addEventListener("pointerdown", (e) => {
    start = { x: e.clientX, y: e.clientY, t: Date.now() };
  });
  stage.addEventListener("pointerup", (e) => {
    if (!start) return;
    const dx = e.clientX - start.x;
    const dy = e.clientY - start.y;
    if (Math.abs(dx) > 48 && Math.abs(dx) > Math.abs(dy) * 1.4) {
      go(dx < 0 ? 1 : -1);
    }
    start = null;
  });

  // Where to open: ?p=23 (1-based, as printed).
  const wanted = Number(new URLSearchParams(location.search).get("p"));
  const startPage =
    Number.isFinite(wanted) && wanted > 0 ? clamp(wanted - 1) : 0;
  layers[front].src = url(startPage);
  layers[front].style.opacity = "1";
  layers[front].style.zIndex = "1";
  layers[1 - front].style.opacity = "0";
  current = -1;
  paint(startPage, 1);

  // The week links on the site know their page; if a week page exists, deep-link to it.
  root.querySelectorAll("[data-reader-jump]").forEach((el) => {
    el.addEventListener("click", (e) => {
      e.preventDefault();
      const p = Number(el.dataset.readerJump);
      if (Number.isFinite(p)) paint(clamp(p - 1), p - 1 >= current ? 1 : -1);
    });
  });
})();
