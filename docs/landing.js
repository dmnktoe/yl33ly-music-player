const repository = "dmnktoe/yl33ly-music-player";
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

function startSpectrum(canvas) {
  const context = canvas.getContext("2d");
  const step = 22;
  const bands = 31;
  const rows = 8;
  const title = canvas.parentElement.querySelector("h1");
  const tints = ["teal", "blue", "indigo", "purple", "pink", "red", "orange"];
  const style = getComputedStyle(document.documentElement);
  const hues = tints.map((tint) => style.getPropertyValue(`--tint-${tint}`).trim());
  const seeds = new Map();
  const levels = new Array(bands).fill(0);
  let width = 0;
  let height = 0;
  let visible = true;
  let lastFrame = 0;

  function seed(column, row) {
    const key = column * 1000 + row;
    if (!seeds.has(key)) {
      const value = Math.sin(column * 127.1 + row * 311.7) * 43758.5453;
      seeds.set(key, value - Math.floor(value));
    }
    return seeds.get(key);
  }

  function resize() {
    const ratio = Math.min(window.devicePixelRatio || 1, 2);
    width = canvas.clientWidth;
    height = canvas.clientHeight;
    canvas.width = Math.round(width * ratio);
    canvas.height = Math.round(height * ratio);
    context.setTransform(ratio, 0, 0, ratio, 0, 0);
    draw(performance.now());
  }

  function level(band, time) {
    const position = band / (bands - 1);
    const dome = Math.sin(position * Math.PI) ** 0.8;
    const wave =
      Math.sin(time * 0.0011 + band * 0.55) * 0.5 +
      Math.sin(time * 0.0017 - band * 0.31) * 0.3 +
      Math.sin(time * 0.0031 + band * 1.7) * 0.2;
    return dome * (0.66 + 0.34 * wave);
  }

  function draw(time) {
    context.clearRect(0, 0, width, height);
    const columns = Math.floor(width / step);
    const offset = (width - (columns - 1) * step) / 2;
    const fieldRows = Math.floor(height / step);
    const firstBand = Math.round((columns - bands) / 2);
    const ceiling = title.getBoundingClientRect().top - canvas.getBoundingClientRect().top;
    const baseline = Math.floor((ceiling - step * 1.4) / step);

    context.fillStyle = "rgba(17, 17, 18, 0.1)";
    for (let column = 0; column < columns; column += 1) {
      for (let row = 2; row < fieldRows; row += 1) {
        const edge = Math.min(column, columns - 1 - column) / 6;
        if (seed(column, row) > 0.42 + Math.min(edge, 1) * 0.3) continue;
        context.beginPath();
        context.arc(offset + column * step, row * step, 1, 0, Math.PI * 2);
        context.fill();
      }
    }

    for (let band = 0; band < bands; band += 1) {
      const column = firstBand + band;
      if (column < 1 || column > columns - 2) continue;
      levels[band] += (level(band, time) - levels[band]) * 0.35;
      const lit = Math.max(1, Math.round(levels[band] * rows));
      const hue = hues[Math.min(hues.length - 1, Math.floor((band / bands) * hues.length))];
      for (let dot = 0; dot < lit; dot += 1) {
        const peak = dot === lit - 1;
        if (!peak && seed(column, dot + 50) > 0.8) continue;
        context.globalAlpha = peak ? 1 : 0.32 + 0.55 * (dot / rows);
        context.fillStyle = hue;
        context.beginPath();
        context.arc(offset + column * step, (baseline - dot) * step, peak ? 1.9 : 1.6, 0, Math.PI * 2);
        context.fill();
      }
    }
    context.globalAlpha = 1;
  }

  function tick(time) {
    if (visible && !document.hidden && time - lastFrame > 90) {
      lastFrame = time;
      draw(time);
    }
    if (!reducedMotion.matches) requestAnimationFrame(tick);
  }

  new ResizeObserver(resize).observe(canvas);
  new IntersectionObserver(([entry]) => {
    visible = entry.isIntersecting;
  }).observe(canvas);
  reducedMotion.addEventListener("change", () => requestAnimationFrame(tick));
  resize();
  requestAnimationFrame(tick);
}

function followPointer(button) {
  button.addEventListener("pointermove", (event) => {
    const box = button.getBoundingClientRect();
    const share = ((event.clientX - box.left) / box.width) * 100;
    button.classList.add("is-tracking");
    button.style.setProperty("--glow-x", `${Math.min(92, Math.max(8, share)).toFixed(1)}%`);
  });
  button.addEventListener("pointerleave", () => {
    button.classList.remove("is-tracking");
    button.style.removeProperty("--glow-x");
  });
}

function swap(image, source, alt) {
  if (image.getAttribute("src") === source) return;
  const next = new Image();
  image.classList.add("is-swapping");
  next.onload = next.onerror = () => {
    image.src = source;
    if (alt) image.alt = alt;
    image.classList.remove("is-swapping");
  };
  next.src = source;
}

function wireScreens() {
  const tabs = [...document.querySelectorAll(".tabs__tab")];
  const panel = document.getElementById("mac-panel");
  const shots = [...document.querySelectorAll("[data-shot]")];
  const radios = [...document.querySelectorAll('input[name="appearance"]')];

  function appearance() {
    return radios.find((radio) => radio.checked).value;
  }

  function render() {
    for (const shot of shots) {
      swap(shot, `${shot.dataset.shot}-${shot.dataset.view}-${appearance()}.png`, shot.dataset.alt);
    }
  }

  function select(tab, focus) {
    for (const other of tabs) {
      const chosen = other === tab;
      other.setAttribute("aria-selected", String(chosen));
      other.tabIndex = chosen ? 0 : -1;
    }
    const shot = panel.querySelector("img");
    shot.dataset.view = tab.dataset.view;
    shot.dataset.alt = tab.dataset.alt;
    panel.setAttribute("aria-labelledby", tab.id);
    if (focus) tab.focus();
    tab.scrollIntoView({ block: "nearest", inline: "nearest" });
    render();
  }

  tabs.forEach((tab, index) => {
    tab.addEventListener("click", () => select(tab, false));
    tab.addEventListener("keydown", (event) => {
      const moves = { ArrowRight: 1, ArrowLeft: -1 };
      if (event.key in moves) {
        event.preventDefault();
        select(tabs[(index + moves[event.key] + tabs.length) % tabs.length], true);
      } else if (event.key === "Home") {
        event.preventDefault();
        select(tabs[0], true);
      } else if (event.key === "End") {
        event.preventDefault();
        select(tabs[tabs.length - 1], true);
      }
    });
  });

  for (const radio of radios) radio.addEventListener("change", render);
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
    version.textContent = release.tag_name;
    version.hidden = false;
  } catch {
    return;
  }
}

const spectrum = document.querySelector(".hero__spectrum");
if (spectrum) startSpectrum(spectrum);
document.querySelectorAll(".magic").forEach(followPointer);
document.querySelectorAll("[data-copy]").forEach(wireCopy);
wireScreens();
linkLatestRelease();
