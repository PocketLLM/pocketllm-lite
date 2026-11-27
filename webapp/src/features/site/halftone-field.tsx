'use client';

import { useEffect, useRef } from 'react';

/* Small seeded value noise, enough for soft drifting terrain. */
const TABLE = (() => {
  const t = new Float32Array(512);
  let s = 1234567;
  for (let i = 0; i < 512; i++) {
    s = (s * 1664525 + 1013904223) >>> 0;
    t[i] = s / 4294967296;
  }
  return t;
})();
const hash = (i: number, j: number, k: number) => TABLE[(i * 73 + j * 151 + k * 211) & 511];
function noise3(x: number, y: number, z: number) {
  const xi = Math.floor(x), yi = Math.floor(y), zi = Math.floor(z);
  let fx = x - xi, fy = y - yi, fz = z - zi;
  fx = fx * fx * (3 - 2 * fx);
  fy = fy * fy * (3 - 2 * fy);
  fz = fz * fz * (3 - 2 * fz);
  const a = hash(xi, yi, zi) + (hash(xi + 1, yi, zi) - hash(xi, yi, zi)) * fx;
  const b = hash(xi, yi + 1, zi) + (hash(xi + 1, yi + 1, zi) - hash(xi, yi + 1, zi)) * fx;
  const c = hash(xi, yi, zi + 1) + (hash(xi + 1, yi, zi + 1) - hash(xi, yi, zi + 1)) * fx;
  const d = hash(xi, yi + 1, zi + 1) + (hash(xi + 1, yi + 1, zi + 1) - hash(xi, yi + 1, zi + 1)) * fx;
  const e = a + (b - a) * fy;
  const f = c + (d - c) * fy;
  return e + (f - e) * fz;
}
const smooth = (a: number, b: number, v: number) => {
  const t = Math.min(1, Math.max(0, (v - a) / (b - a)));
  return t * t * (3 - 2 * t);
};

/**
 * A drifting halftone landscape: rows of ink dots whose size follows a slow
 * noise terrain, densest along each hill's top edge and fading below. The
 * centre stays clear for the headline. Pauses off screen, in background tabs
 * and under reduced motion (one still frame).
 */
export function HalftoneField({ className }: { className?: string }) {
  const ref = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const canvas = ref.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    let width = 0;
    let height = 0;
    let raf = 0;
    let visible = true;
    let last = 0;
    let t = 7.3;

    const resize = () => {
      const rect = canvas.getBoundingClientRect();
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      width = rect.width;
      height = rect.height;
      canvas.width = Math.round(width * dpr);
      canvas.height = Math.round(height * dpr);
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      draw();
    };

    const draw = () => {
      ctx.clearRect(0, 0, width, height);
      if (!width || !height) return;
      const narrow = width < 640;
      const colGap = narrow ? 5 : 6;
      const rowGap = narrow ? 9 : 11;
      const big = narrow ? 1.85 : 2.3;
      const cx = width / 2;
      const bandTop = height * (narrow ? 0.62 : 0.36);
      const bandBottom = height * (narrow ? 0.87 : 0.9);
      const span = bandBottom - bandTop;
      const clearHalf = narrow ? 0 : Math.min(340, Math.max(255, width * 0.22));

      ctx.fillStyle = '#121214';
      for (let y = bandTop; y < bandBottom; y += rowGap) {
        const row = Math.round(y / rowGap);
        ctx.beginPath();
        for (let x = colGap / 2; x < width; x += colGap) {
          const drift = x * 0.0036 + t * 0.05;
          // Top crest and a slanted lower edge make each hill an island.
          const top = bandTop + span * (0.0 + 0.36 * noise3(drift, 3.1, t * 0.025));
          const bottom = top + span * (0.42 + 0.55 * noise3(drift * 1.3 + 9.4, 7.7, t * 0.02));
          if (y < top || y > bottom) continue;
          const depth = (y - top) / (bottom - top + 1);
          // Strongest just under the crest, thinning towards the lower edge.
          let v = (1 - smooth(0.2, 1.05, depth)) * 0.95 + (depth < 0.14 ? 0.3 : 0);
          // Clumps and gaps: a coarse field plus a fine horizontal streak.
          const coarse = noise3(x * 0.012 + t * 0.08, row * 0.16, t * 0.15);
          const streak = noise3(x * 0.05 - t * 0.2, row * 0.9, 4.2);
          v *= (narrow ? 0.3 : 0.45) + 0.9 * coarse + 0.4 * (streak - 0.5);
          if (clearHalf) {
            v *= smooth(clearHalf * 0.6, clearHalf * 1.5, Math.abs(x - cx));
          }
          // Quantised sizes, like a halftone screen.
          let r = 0;
          if (v > 0.68) r = big;
          else if (v > 0.5) r = big * 0.72;
          else if (v > 0.34) r = big * 0.5;
          else if (v > 0.2) r = big * 0.34;
          if (!r) continue;
          ctx.moveTo(x + r, y);
          ctx.arc(x, y, r, 0, Math.PI * 2);
        }
        ctx.fill();
      }
    };

    const loop = (now: number) => {
      raf = 0;
      if (!visible || document.hidden) return;
      // ~30 fps is plenty for a slow drift and halves the work.
      if (now - last > 33) {
        t += (now - last > 200 ? 33 : now - last) / 1000;
        last = now;
        draw();
      }
      raf = requestAnimationFrame(loop);
    };
    const start = () => {
      if (reduce || raf) return;
      last = performance.now();
      raf = requestAnimationFrame(loop);
    };

    const ro = new ResizeObserver(resize);
    ro.observe(canvas);
    const io = new IntersectionObserver(([entry]) => {
      visible = entry.isIntersecting;
      if (visible) start();
    });
    io.observe(canvas);
    const onVisibility = () => {
      if (!document.hidden) start();
    };
    document.addEventListener('visibilitychange', onVisibility);
    resize();
    start();

    return () => {
      cancelAnimationFrame(raf);
      ro.disconnect();
      io.disconnect();
      document.removeEventListener('visibilitychange', onVisibility);
    };
  }, []);

  return <canvas ref={ref} className={className} aria-hidden="true" />;
}
