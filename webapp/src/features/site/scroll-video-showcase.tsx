'use client';

import { useEffect, useRef, useState } from 'react';

export type ScrollChapter = {
  id: string;
  step: string;
  title: string;
  body: string;
  /** Center timestamp in seconds inside code-mode-showcase.mp4 (0..18s). */
  timeSec: number;
};

const TOTAL_DURATION_SEC = 18;

export function ScrollVideoShowcase({
  src,
  poster,
  chapters,
}: {
  src: string;
  poster: string;
  chapters: ScrollChapter[];
}) {
  const containerRef = useRef<HTMLDivElement>(null);
  const videoRef = useRef<HTMLVideoElement>(null);
  const targetTimeRef = useRef(0);
  const rafRef = useRef<number | null>(null);
  const [activeIndex, setActiveIndex] = useState(0);
  const [progress, setProgress] = useState(0);
  const [reducedMotion, setReducedMotion] = useState(false);

  useEffect(() => {
    const mq = window.matchMedia('(prefers-reduced-motion: reduce)');
    setReducedMotion(mq.matches);
    const onChange = (e: MediaQueryListEvent) => setReducedMotion(e.matches);
    mq.addEventListener('change', onChange);
    return () => mq.removeEventListener('change', onChange);
  }, []);

  useEffect(() => {
    if (reducedMotion) return;

    const updateFromScroll = () => {
      const el = containerRef.current;
      if (!el) return;
      const rect = el.getBoundingClientRect();
      const scrollable = Math.max(1, el.offsetHeight - window.innerHeight);
      const raw = (-rect.top) / scrollable;
      const clamped = Math.max(0, Math.min(1, raw));
      setProgress(clamped);

      const video = videoRef.current;
      const duration =
        video && Number.isFinite(video.duration) && video.duration > 0
          ? video.duration
          : TOTAL_DURATION_SEC;
      targetTimeRef.current = clamped * Math.max(0.1, duration - 0.05);

      const idx = Math.min(
        chapters.length - 1,
        Math.floor(clamped * chapters.length)
      );
      setActiveIndex(idx);
    };

    const tick = () => {
      const video = videoRef.current;
      if (video && video.readyState >= 2) {
        const diff = targetTimeRef.current - video.currentTime;
        if (Math.abs(diff) > 0.025) {
          video.currentTime = video.currentTime + diff * 0.22;
        }
      }
      rafRef.current = window.requestAnimationFrame(tick);
    };

    updateFromScroll();
    window.addEventListener('scroll', updateFromScroll, { passive: true });
    window.addEventListener('resize', updateFromScroll, { passive: true });
    rafRef.current = window.requestAnimationFrame(tick);

    return () => {
      window.removeEventListener('scroll', updateFromScroll);
      window.removeEventListener('resize', updateFromScroll);
      if (rafRef.current !== null) window.cancelAnimationFrame(rafRef.current);
    };
  }, [chapters.length, reducedMotion]);

  const jumpToChapter = (index: number, timeSec: number) => {
    setActiveIndex(index);
    targetTimeRef.current = timeSec;
    const video = videoRef.current;
    if (video) {
      video.currentTime = timeSec;
    }
    const el = containerRef.current;
    if (!el || reducedMotion) return;
    const scrollable = Math.max(1, el.offsetHeight - window.innerHeight);
    const targetTop =
      window.scrollY +
      el.getBoundingClientRect().top +
      (index / Math.max(1, chapters.length - 1)) * scrollable;
    window.scrollTo({ top: targetTop, behavior: 'smooth' });
  };

  return (
    <div ref={containerRef} className="code-scroll-showcase">
      <div className="code-scroll-grid">
        {/* Sticky phone video stage */}
        <div className="code-scroll-stage">
          <div className="code-phone-shell">
            <video
              ref={videoRef}
              src={src}
              poster={poster}
              muted
              playsInline
              preload="auto"
              controls={reducedMotion}
              aria-label="Blorple Code Mode interactive walkthrough"
            />
            <div className="code-progress-track" aria-hidden="true">
              <div
                className="code-progress-fill"
                style={{ width: `${Math.round(progress * 100)}%` }}
              />
            </div>
          </div>
          <p className="code-scroll-caption">
            {chapters[activeIndex]?.step} — {chapters[activeIndex]?.title}
          </p>
        </div>

        {/* Synchronized scroll narrative chapters */}
        <div className="code-scroll-chapters">
          {chapters.map((ch, idx) => {
            const active = idx === activeIndex;
            return (
              <button
                key={ch.id}
                type="button"
                onClick={() => jumpToChapter(idx, ch.timeSec)}
                className={`code-chapter-card${active ? ' is-active' : ''}`}
              >
                <span className="code-chapter-step">{ch.step}</span>
                <h3>{ch.title}</h3>
                <p>{ch.body}</p>
              </button>
            );
          })}
        </div>
      </div>
    </div>
  );
}
