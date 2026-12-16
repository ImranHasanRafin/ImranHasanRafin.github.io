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
  const links = [...nav.querySelectorAll("a")];
  const seen = new IntersectionObserver(entries => {
    for (const entry of entries) {
      const link = links.find(a => a.hash === "#" + entry.target.id);
      if (entry.isIntersecting) link.setAttribute("aria-current", "true");
      else link.removeAttribute("aria-current");
    }
  }, { rootMargin: "-45% 0px -54% 0px" });
  for (const a of links) seen.observe(document.querySelector(a.hash));

  // Photo viewer. Without JavaScript the photos still open as plain links.
  const viewer = document.getElementById("viewer");
  const image = document.getElementById("viewerImage");
  const text = document.getElementById("viewerText");
  for (const link of document.querySelectorAll(".photo")) {
    link.addEventListener("click", e => {
      if (e.ctrlKey || e.metaKey || e.shiftKey) return;
      e.preventDefault();
      const alt = link.querySelector("img").alt;
      image.src = link.href;
      image.alt = alt;
      text.textContent = alt;
      viewer.showModal();
    });
  }
  document.getElementById("viewerClose").addEventListener("click", () => viewer.close());
  viewer.addEventListener("click", e => { if (e.target === viewer) viewer.close(); });

  // Copy email
  const copy = document.getElementById("copyEmail");
  copy.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText("imranhasanrafin@gmail.com");
      copy.textContent = "Copied";
    } catch {
      copy.textContent = "Press and hold the address to copy";
    }
    setTimeout(() => { copy.textContent = "Copy email"; }, 2500);
  });
}
