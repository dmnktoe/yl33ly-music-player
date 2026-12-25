const repository = "dmnktoe/yl33ly-music-player";
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

document.documentElement.classList.add("js");

let lastScroll = window.scrollY;
let scrollEnergy = 0;

function clamp(value, low, high) {
  return Math.min(high, Math.max(low, value));
}

function revealOnScroll() {
  const observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        entry.target.classList.add("is-in");
        observer.unobserve(entry.target);
      }
    },
    { rootMargin: "0px 0px -12% 0px" },
  );
  document.querySelectorAll("[data-reveal]").forEach((element) => observer.observe(element));
}

function followScroll() {
  const nav = document.querySelector("[data-nav]");
  const tiles = [...document.querySelectorAll("main > [data-tone]")];
  const scrub = document.querySelector("[data-scrub]");
  const links = [...nav.querySelectorAll(".nav__links a")];
  const targets = links.map((link) => document.querySelector(link.getAttribute("href")));
  let queued = false;

  function update() {
    queued = false;
    if (scrub) {
      const box = scrub.getBoundingClientRect();
      const travel = box.height - window.innerHeight;
      const raw = clamp(-box.top / travel, 0, 1);
      const night = clamp((raw - 0.3) / 0.4, 0, 1);
      scrub.style.setProperty("--r", clamp(raw / 0.3, 0, 1).toFixed(3));
      scrub.style.setProperty("--p", night.toFixed(3));
      scrub.dataset.tone = night > 0.5 ? "dark" : "light";
    }
    const line = nav.getBoundingClientRect().bottom - nav.offsetHeight / 2;
    const under = tiles.find((tile) => {
      const box = tile.getBoundingClientRect();
      return box.top <= line && box.bottom > line;
    });
    nav.dataset.tone = under ? under.dataset.tone : "light";
    const reading = window.innerHeight * 0.4;
    let current = -1;
    targets.forEach((target, index) => {
      if (target.getBoundingClientRect().top <= reading) current = index;
    });
    links.forEach((link, index) => {
      if (index === current) link.setAttribute("aria-current", "true");
      else link.removeAttribute("aria-current");
    });
  }

  function queue() {
    if (queued) return;
    queued = true;
    requestAnimationFrame(update);
  }

  window.addEventListener("scroll", queue, { passive: true });
  window.addEventListener("resize", queue);
  update();
}

function trackScroll() {
  if (reducedMotion.matches) return;
  const visible = new Set();
  let queued = false;

  function update() {
    queued = false;
    const height = window.innerHeight;
    for (const element of visible) {
      const box = element.getBoundingClientRect();
      const through = clamp((height - box.top) / (height + box.height), 0, 1);
      const entry = clamp((height - box.top) / (height * 0.45), 0, 1);
      element.style.setProperty("--v", through.toFixed(3));
      element.style.setProperty("--e", entry.toFixed(3));
    }
  }

  function queue() {
    if (queued) return;
    queued = true;
    requestAnimationFrame(update);
  }

  const observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (entry.isIntersecting) visible.add(entry.target);
        else visible.delete(entry.target);
      }
      queue();
    },
    { rootMargin: "15% 0px" },
  );
  document.querySelectorAll("[data-scroll]").forEach((element) => observer.observe(element));

  window.addEventListener("scroll", () => {
    const position = window.scrollY;
    scrollEnergy = Math.min(1, scrollEnergy + Math.abs(position - lastScroll) / 500);
    lastScroll = position;
    queue();
  }, { passive: true });
  window.addEventListener("resize", queue);
}

function nearest(track) {
  const items = [...track.children];
  const middle = track.scrollLeft + track.clientWidth / 2;
  let best = 0;
  items.forEach((item, index) => {
    const centre = item.offsetLeft + item.offsetWidth / 2;
    const bestCentre = items[best].offsetLeft + items[best].offsetWidth / 2;
    if (Math.abs(centre - middle) < Math.abs(bestCentre - middle)) best = index;
  });
  return best;
}

function wireGallery(gallery) {
  const track = gallery.querySelector("[data-gallery-track]");
  const dots = gallery.querySelector("[data-gallery-dots]");
  const toggle = gallery.querySelector("[data-gallery-toggle]");
  const items = [...track.children];
  const interval = 5000;
  let current = 0;
  let timer = 0;
  let visible = false;
  let wanted = !reducedMotion.matches;

  gallery.style.setProperty("--gallery-interval", `${interval}ms`);

  const buttons = items.map((item, index) => {
    const button = document.createElement("button");
    button.type = "button";
    button.setAttribute("aria-label", `Highlight ${index + 1} of ${items.length}`);
    button.addEventListener("click", () => {
      go(index);
      schedule();
    });
    dots.append(button);
    return button;
  });

  function mark(index) {
    current = index;
    buttons.forEach((button, at) => {
      if (at === index) button.setAttribute("aria-current", "true");
      else button.removeAttribute("aria-current");
    });
  }

  function go(index) {
    const item = items[index];
    const left = item.offsetLeft - (track.clientWidth - item.offsetWidth) / 2;
    track.scrollTo({ left, behavior: reducedMotion.matches ? "auto" : "smooth" });
    mark(index);
  }

  function schedule() {
    clearTimeout(timer);
    const playing = wanted && visible && !document.hidden;
    gallery.classList.toggle("is-playing", playing);
    toggle.setAttribute("aria-label", wanted ? "Pause the highlights" : "Play the highlights");
    if (!playing) return;
    const active = buttons[current];
    active.removeAttribute("aria-current");
    void active.offsetWidth;
    active.setAttribute("aria-current", "true");
    timer = setTimeout(() => {
      go((current + 1) % items.length);
      schedule();
    }, interval);
  }

  let settle = 0;
  track.addEventListener("scroll", () => {
    clearTimeout(settle);
    settle = setTimeout(() => {
      const index = nearest(track);
      if (index !== current) {
        mark(index);
        schedule();
      }
    }, 140);
  }, { passive: true });

  for (const type of ["pointerdown", "wheel", "keydown"]) {
    track.addEventListener(type, () => {
      wanted = false;
      schedule();
    }, { passive: true });
  }

  toggle.addEventListener("click", () => {
    wanted = !wanted;
    schedule();
  });

  new IntersectionObserver(([entry]) => {
    visible = entry.isIntersecting;
    schedule();
  }, { threshold: 0.5 }).observe(track);
  document.addEventListener("visibilitychange", schedule);

  mark(0);
}

function wireRail(rail) {
  const track = rail.querySelector("[data-rail-track]");
  const previous = rail.querySelector("[data-rail-previous]");
  const next = rail.querySelector("[data-rail-next]");

  [...track.children].forEach((item, index) => item.style.setProperty("--n", Math.min(index, 5)));

  function refresh() {
    const end = track.scrollWidth - track.clientWidth;
    previous.disabled = track.scrollLeft < 4;
    next.disabled = track.scrollLeft > end - 4;
  }

  function page(direction) {
    const card = track.firstElementChild;
    const gap = parseFloat(getComputedStyle(track).columnGap) || 0;
    const step = card.offsetWidth + gap;
    const count = Math.max(1, Math.floor((track.clientWidth * 0.8) / step));
    track.scrollBy({ left: direction * step * count, behavior: reducedMotion.matches ? "auto" : "smooth" });
  }

  previous.addEventListener("click", () => page(-1));
  next.addEventListener("click", () => page(1));
  track.addEventListener("scroll", refresh, { passive: true });
  new ResizeObserver(refresh).observe(track);
  refresh();
}

function wireExplorer(explorer) {
  const items = [...explorer.querySelectorAll(".explorer__item")];
  const frames = [...explorer.querySelectorAll(".explorer__frames img")];
  for (const item of items) {
    item.addEventListener("click", () => {
      for (const other of items) other.setAttribute("aria-expanded", String(other === item));
      frames.forEach((frame, index) => frame.classList.toggle("is-current", index === Number(item.dataset.frame)));
    });
  }
}

function wirePairs(pairs) {
  const items = [...pairs.querySelectorAll("details")];
  const frames = [...pairs.querySelectorAll(".pairs__frame")];
  items.forEach((item, position) => {
    item.addEventListener("toggle", () => {
      if (!item.open) return;
      frames.forEach((frame, index) => frame.classList.toggle("is-current", index === position));
    });
  });

  const list = pairs.querySelector(".pairs__list");
  let measuredWidth = 0;
  const reserveHeight = () => {
    const opened = items.find((item) => item.open);
    list.style.minHeight = "";
    const heights = items.map((item) => {
      item.open = true;
      return list.offsetHeight;
    });
    for (const item of items) item.open = item === opened;
    list.style.minHeight = `${Math.max(...heights)}px`;
  };
  new ResizeObserver(() => {
    if (list.offsetWidth === measuredWidth) return;
    measuredWidth = list.offsetWidth;
    reserveHeight();
  }).observe(list);
  document.fonts.ready.then(reserveHeight);
}

function runMarquee(marquee) {
  if (reducedMotion.matches) return;
  const row = marquee.querySelector(".marquee__row");
  for (const item of [...row.children]) {
    const copy = item.cloneNode(true);
    copy.setAttribute("aria-hidden", "true");
    row.append(copy);
  }
  marquee.classList.add("is-running");
}

function runWall(wall) {
  if (reducedMotion.matches) return;
  new IntersectionObserver(([entry]) => {
    wall.classList.toggle("is-running", entry.isIntersecting);
  }).observe(wall);
}

function startSpectrum(canvas) {
  const context = canvas.getContext("2d");
  const step = 14;
  const style = getComputedStyle(document.documentElement);
  const peakColour = style.getPropertyValue("--palette-control-on-dark").trim();
  const levels = [];
  let width = 0;
  let height = 0;
  let visible = false;
  let lastFrame = 0;

  function resize() {
    const ratio = Math.min(window.devicePixelRatio || 1, 2);
    width = canvas.clientWidth;
    height = canvas.clientHeight;
    canvas.width = Math.round(width * ratio);
    canvas.height = Math.round(height * ratio);
    context.setTransform(ratio, 0, 0, ratio, 0, 0);
    draw(performance.now());
  }

  function level(band, bands, time) {
    const position = band / (bands - 1);
    const dome = Math.sin(position * Math.PI) ** 0.7;
    const wave =
      Math.sin(time * 0.0013 + band * 0.42) * 0.45 +
      Math.sin(time * 0.0021 - band * 0.27) * 0.3 +
      Math.sin(time * 0.0037 + band * 1.3) * 0.25;
    return Math.min(1, dome * (0.62 + 0.38 * wave) * (0.78 + 0.6 * scrollEnergy));
  }

  function draw(time) {
    context.clearRect(0, 0, width, height);
    scrollEnergy *= 0.88;
    const bands = Math.floor(width / step);
    const rows = Math.floor(height / step) - 1;
    const offset = (width - (bands - 1) * step) / 2;
    for (let band = 0; band < bands; band += 1) {
      const target = level(band, bands, time);
      levels[band] = (levels[band] ?? target) + (target - (levels[band] ?? target)) * 0.4;
      const lit = Math.max(1, Math.round(levels[band] * rows));
      for (let dot = 0; dot < lit; dot += 1) {
        const peak = dot === lit - 1;
        context.globalAlpha = peak ? 1 : 0.16 + 0.5 * (dot / rows);
        context.fillStyle = peak ? peakColour : "#ffffff";
        context.beginPath();
        context.arc(offset + band * step, height - step / 2 - dot * step, peak ? 2.4 : 1.9, 0, Math.PI * 2);
        context.fill();
      }
    }
    context.globalAlpha = 1;
  }

  function tick(time) {
    if (visible && !document.hidden && time - lastFrame > 70) {
      lastFrame = time;
      draw(time);
    }
    if (!reducedMotion.matches) requestAnimationFrame(tick);
  }

  new ResizeObserver(resize).observe(canvas);
  new IntersectionObserver(([entry]) => {
    visible = entry.isIntersecting;
  }).observe(canvas);
  resize();
  requestAnimationFrame(tick);
}

function wireCopy(button) {
  const label = button.querySelector("[data-copy-label]");
  const idle = label.textContent;
  button.addEventListener("click", async () => {
    const text = document.getElementById(button.dataset.copy).textContent;
    try {
      await navigator.clipboard.writeText(text);
      label.textContent = "Copied";
    } catch {
      label.textContent = "Copy failed, select the text";
    }
    setTimeout(() => {
      label.textContent = idle;
    }, 1800);
  });
}

async function linkLatestRelease() {
  try {
    const response = await fetch(`https://api.github.com/repos/${repository}/releases/latest`, {
      headers: { Accept: "application/vnd.github+json" },
    });
    if (!response.ok) return;
    const release = await response.json();
    const image = release.assets.find((asset) => asset.name.endsWith(".dmg"));
    if (image) {
      for (const link of document.querySelectorAll("[data-download]")) {
        link.href = image.browser_download_url;
      }
    }
    const version = document.querySelector("[data-version]");
    version.textContent = `Version ${release.tag_name.replace(/^v/, "")}.`;
    version.hidden = false;
  } catch {
    return;
  }
}

revealOnScroll();
followScroll();
trackScroll();
document.querySelectorAll("[data-gallery]").forEach(wireGallery);
document.querySelectorAll("[data-rail]").forEach(wireRail);
document.querySelectorAll("[data-explorer]").forEach(wireExplorer);
document.querySelectorAll("[data-pairs]").forEach(wirePairs);
document.querySelectorAll("[data-marquee]").forEach(runMarquee);
document.querySelectorAll("[data-wall]").forEach(runWall);
document.querySelectorAll("[data-spectrum]").forEach(startSpectrum);
document.querySelectorAll("[data-copy]").forEach(wireCopy);
linkLatestRelease();
