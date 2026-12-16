{
  // Phone menu
  const button = document.getElementById("menuButton");
  const nav = document.getElementById("nav");
  const setMenu = open => {
    nav.classList.toggle("open", open);
    button.setAttribute("aria-expanded", open);
    button.textContent = open ? "Close" : "Menu";
  };
  button.addEventListener("click", () => setMenu(!nav.classList.contains("open")));
  nav.addEventListener("click", e => { if (e.target.closest("a")) setMenu(false); });
  document.addEventListener("keydown", e => {
    if (e.key === "Escape" && nav.classList.contains("open")) { setMenu(false); button.focus(); }
  });

  // Mark the section being read in the top bar
  const links = [...nav.querySelectorAll("a")].filter(a => a.hash && document.querySelector(a.hash));
  const seen = new IntersectionObserver(entries => {
    for (const entry of entries) {
      const link = links.find(a => a.hash === "#" + entry.target.id);
      if (entry.isIntersecting) link.setAttribute("aria-current", "true");
      else link.removeAttribute("aria-current");
    }
  }, { rootMargin: "-45% 0px -54% 0px" });
  for (const a of links) seen.observe(document.querySelector(a.hash));

  // Photo gallery: a photo grows from its place on the page to fill the screen.
  // Without JavaScript the photos still open as plain links.
  const viewer = document.getElementById("viewer");
  const image = document.getElementById("viewerImage");
  const text = document.getElementById("viewerText");
  const count = document.getElementById("viewerCount");
  const photos = [...document.querySelectorAll(".photo")];
  const calm = matchMedia("(prefers-reduced-motion: reduce)");
  let at = 0;

  const thumb = i => photos[i].querySelector("img");
  const load = i => { const img = new Image(); img.src = photos[i].href; return img.decode().catch(() => {}); };
  const onScreen = el => { const b = el.getBoundingClientRect(); return b.bottom > 60 && b.top < innerHeight; };
  const show = i => {
    at = i;
    const small = thumb(i);
    const wide = small.getAttribute("width"), tall = small.getAttribute("height");
    image.width = wide;
    image.height = tall;
    image.style.setProperty("--ratio", wide / tall);
    image.style.setProperty("--most", wide + "px");
    image.src = photos[i].href;
    image.alt = small.alt;
    text.textContent = small.alt;
    count.textContent = `${i + 1} of ${photos.length}`;
  };
  // Moves from one element to another as if they were the same photo
  const morph = async (from, to, change) => {
    if (!document.startViewTransition || calm.matches) return change();
    if (from) from.style.viewTransitionName = "photo";
    const move = document.startViewTransition(() => {
      if (from) from.style.viewTransitionName = "";
      change();
      if (to) to.style.viewTransitionName = "photo";
    });
    move.ready.catch(() => {});
    await move.finished.catch(() => {});
    if (to) to.style.viewTransitionName = "";
  };
  const ready = i => Promise.race([load(i), new Promise(r => setTimeout(r, 600))]);
  const open = async i => {
    await ready(i);
    if (viewer.open) return;
    morph(thumb(i), image, () => { show(i); viewer.showModal(); });
  };
  const close = () => {
    if (!viewer.open) return;
    const back = thumb(at);
    morph(image, onScreen(back) ? back : null, () => viewer.close());
  };
  const step = async way => {
    const i = (at + way + photos.length) % photos.length;
    at = i;
    await ready(i);
    if (!viewer.open || at !== i) return;
    show(i);
    load((i + way + photos.length) % photos.length);
  };

  photos.forEach((link, i) => {
    link.addEventListener("pointerenter", () => load(i), { once: true });
    link.addEventListener("click", e => {
      if (e.ctrlKey || e.metaKey || e.shiftKey) return;
      e.preventDefault();
      open(i);
    });
  });
  document.getElementById("viewerBack").addEventListener("click", () => step(-1));
  document.getElementById("viewerNext").addEventListener("click", () => step(1));
  document.getElementById("viewerClose").addEventListener("click", close);
  viewer.addEventListener("cancel", e => { e.preventDefault(); close(); });
  viewer.addEventListener("click", e => { if (e.target === viewer) close(); });
  viewer.addEventListener("keydown", e => {
    if (e.key === "ArrowLeft") step(-1);
    if (e.key === "ArrowRight") step(1);
  });
  let startX = 0, startY = 0;
  viewer.addEventListener("touchstart", e => {
    startX = e.touches.length === 1 ? e.touches[0].clientX : NaN;
    startY = e.touches[0].clientY;
  }, { passive: true });
  viewer.addEventListener("touchend", e => {
    const x = e.changedTouches[0].clientX - startX, y = e.changedTouches[0].clientY - startY;
    if (Math.abs(x) > 50 && Math.abs(x) > Math.abs(y) * 1.5) step(x < 0 ? 1 : -1);
  });

  // Copy email
  const copy = document.getElementById("copyEmail");
  if (copy) copy.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText("imranhasanrafin@gmail.com");
      copy.textContent = "Copied";
    } catch {
      copy.textContent = "Press and hold the address to copy";
    }
    setTimeout(() => { copy.textContent = "Copy email"; }, 2500);
  });
}
