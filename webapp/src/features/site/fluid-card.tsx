'use client';

import { useEffect, useRef, useState } from 'react';
import type { FluidTone } from './data';

/**
 * A stat card that floods with a soft fluid gradient on hover. Three blurred
 * blobs trail the pointer at different speeds, which reads as liquid. On
 * touch screens the card lights up while it sits in the middle of the
 * viewport instead. Reduced motion keeps the colour but drops the trailing.
 */
export function FluidCard({
  value,
  unit,
  body,
  tone,
}: {
  value: string;
  unit?: string;
  body: string;
  tone: FluidTone;
}) {
  const ref = useRef<HTMLElement>(null);
  const blobs = useRef<(HTMLSpanElement | null)[]>([]);
  const [active, setActive] = useState(false);

  useEffect(() => {
    const card = ref.current;
    if (!card) return;
    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const canHover = window.matchMedia('(hover: hover)').matches;

    // Pointer target (0–1) and each blob's current position.
    const target = { x: 0.35, y: 0.55 };
    const pos = [
      { x: 0.3, y: 0.5, k: 0.14 },
      { x: 0.6, y: 0.4, k: 0.07 },
      { x: 0.45, y: 0.7, k: 0.035 },
    ];
    let raf = 0;
    let running = false;

    const tick = (now: number) => {
      const drift = now / 1000;
      pos.forEach((p, i) => {
        const wobbleX = Math.sin(drift * (0.6 + i * 0.25) + i) * 0.06;
        const wobbleY = Math.cos(drift * (0.5 + i * 0.3) + i * 2) * 0.06;
        p.x += (target.x + wobbleX - p.x) * p.k;
        p.y += (target.y + wobbleY - p.y) * p.k;
        const el = blobs.current[i];
        if (el) {
          el.style.transform = `translate(${(p.x * 100).toFixed(2)}%, ${(p.y * 100).toFixed(2)}%) translate(-50%, -50%)`;
        }
      });
      raf = running ? requestAnimationFrame(tick) : 0;
    };
    const run = (on: boolean) => {
      running = on && !reduce;
      if (running && !raf) raf = requestAnimationFrame(tick);
    };

    const onMove = (e: PointerEvent) => {
      const rect = card.getBoundingClientRect();
      target.x = (e.clientX - rect.left) / rect.width;
      target.y = (e.clientY - rect.top) / rect.height;
    };
    const onEnter = () => {
      setActive(true);
      run(true);
    };
    const onLeave = () => {
      setActive(false);
      // Let the blobs settle while the colour fades, then stop.
      window.setTimeout(() => run(false), 700);
    };

    let io: IntersectionObserver | null = null;
    if (canHover) {
      card.addEventListener('pointermove', onMove);
      card.addEventListener('pointerenter', onEnter);
      card.addEventListener('pointerleave', onLeave);
    } else {
      io = new IntersectionObserver(
        ([entry]) => {
          const on = entry.isIntersecting;
          setActive(on);
          run(on);
        },
        { rootMargin: '-48% 0px -48% 0px' }
      );
      io.observe(card);
    }
    // Place the blobs once so they are not stacked at 0,0.
    tick(performance.now());

    return () => {
      cancelAnimationFrame(raf);
      running = false;
      card.removeEventListener('pointermove', onMove);
      card.removeEventListener('pointerenter', onEnter);
      card.removeEventListener('pointerleave', onLeave);
      io?.disconnect();
    };
  }, []);

  return (
    <article
      ref={ref}
      className={`fluid-card tone-${tone}${active ? ' is-active' : ''}`}
    >
      <div className="fluid-layer" aria-hidden="true">
        {[0, 1, 2].map((i) => (
          <span
            key={i}
            className={`fluid-blob blob-${i}`}
            ref={(el) => {
              blobs.current[i] = el;
            }}
          />
        ))}
      </div>
      <p className="fluid-value">
        {value}
        {unit ? <sup>{unit}</sup> : null}
      </p>
      <p className="fluid-body">{body}</p>
    </article>
  );
}
