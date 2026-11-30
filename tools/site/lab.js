// Creature Lab: plays each creature's animations exactly as their Aseprite-format JSON says (frame regions and
// durations), with zoom, speed, facing, stepping, the area's ground as backdrop, and step sounds.
for (const card of document.querySelectorAll(".creature")) {
  const data = JSON.parse(card.querySelector("script[type='application/json']").textContent);
  const canvas = card.querySelector("canvas"), ctx = canvas.getContext("2d");
  const ui = (n) => card.querySelector(`[data-ui="${n}"]`);
  const sheets = {};
  for (const [tag, a] of Object.entries(data.anims)) { sheets[tag] = new Image(); sheets[tag].src = a.src; }
  const tile = new Image(); tile.src = data.tile;
  for (const tag of Object.keys(data.anims)) ui("anim").add(new Option(tag, tag));
  let tag = ui("anim").value, frame = 0, acc = 0, last = performance.now(), playing = true;

  function sound() {
    const s = data.anims[tag].sounds;
    if (!ui("sound").checked || !s || !s.frames.includes(frame)) return;
    const a = new Audio(s.files[Math.floor(Math.random() * s.files.length)]);
    a.playbackRate = 0.9 + Math.random() * 0.25; a.preservesPitch = false; a.volume = 0.7;
    a.play().catch(() => {});
  }
  function step(d) { const n = data.anims[tag].frames.length; frame = (frame + d + n) % n; sound(); }
  function draw() {
    const z = +ui("zoom").value, f = data.anims[tag].frames[frame].frame;
    const w = Math.max(...Object.values(data.anims).map((a) => a.frames[0].frame.w));
    const h = Math.max(...Object.values(data.anims).map((a) => a.frames[0].frame.h));
    canvas.width = w * z * 4; canvas.height = h * z * 1.5;
    ctx.imageSmoothingEnabled = false;
    if (tile.complete && tile.naturalWidth) {
      for (let y = 0; y < canvas.height; y += 16 * z) for (let x = 0; x < canvas.width; x += 16 * z) ctx.drawImage(tile, x, y, 16 * z, 16 * z);
    }
    ctx.fillStyle = "rgba(0,0,0,.3)";
    ctx.beginPath(); ctx.ellipse(canvas.width / 2, canvas.height - 6 * z, f.w * z * 0.4, 3 * z, 0, 0, 7); ctx.fill();
    ctx.save(); ctx.translate(canvas.width / 2, 0);
    if (ui("flip").checked) ctx.scale(-1, 1);
    if (sheets[tag].complete) ctx.drawImage(sheets[tag], f.x, f.y, f.w, f.h, -f.w * z / 2, canvas.height - (f.h + 4) * z, f.w * z, f.h * z);
    ctx.restore();
    ui("info").textContent = `${tag} frame ${frame + 1}/${data.anims[tag].frames.length} · ${f.w}x${f.h}px · ${data.anims[tag].frames[frame].duration}ms`;
  }
  function tick(now) {
    const dt = (now - last) * +ui("speed").value; last = now;
    if (playing) {
      acc += dt;
      let dur = data.anims[tag].frames[frame].duration;
      while (acc >= dur) { acc -= dur; step(1); dur = data.anims[tag].frames[frame].duration; }
    }
    draw(); requestAnimationFrame(tick);
  }
  ui("anim").onchange = () => { tag = ui("anim").value; frame = 0; acc = 0; };
  ui("play").onclick = () => { playing = !playing; ui("play").textContent = playing ? "Pause" : "Play"; };
  ui("prev").onclick = () => { playing = false; ui("play").textContent = "Play"; step(-1); };
  ui("next").onclick = () => { playing = false; ui("play").textContent = "Play"; step(1); };
  requestAnimationFrame(tick);
}
