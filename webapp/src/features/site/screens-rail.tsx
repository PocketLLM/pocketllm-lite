'use client';

import { useEffect, useRef, useState, type ReactNode } from 'react';

/** One swipeable row of screenshots, with arrow buttons for mouse users. */
export function ScreensRail({ children }: { children: ReactNode }) {
  const rail = useRef<HTMLDivElement>(null);
  const [edge, setEdge] = useState({ start: true, end: false });

  useEffect(() => {
    const el = rail.current;
    if (!el) return;
    const update = () =>
      setEdge({
        start: el.scrollLeft <= 4,
        end: el.scrollLeft + el.clientWidth >= el.scrollWidth - 4,
      });
    update();
    el.addEventListener('scroll', update, { passive: true });
    window.addEventListener('resize', update);
    return () => {
      el.removeEventListener('scroll', update);
      window.removeEventListener('resize', update);
    };
  }, []);

  const step = (direction: 1 | -1) => {
    const el = rail.current;
    if (el) el.scrollBy({ left: direction * el.clientWidth * 0.8, behavior: 'smooth' });
  };

  return (
    <>
      <div className="screens-rail" role="list" ref={rail} tabIndex={0} aria-label="Screenshots">
        {children}
      </div>
      <div className="screens-nav">
        <button type="button" aria-label="Previous screens" disabled={edge.start} onClick={() => step(-1)}>
          ←
        </button>
        <button type="button" aria-label="Next screens" disabled={edge.end} onClick={() => step(1)}>
          →
        </button>
      </div>
    </>
  );
}
