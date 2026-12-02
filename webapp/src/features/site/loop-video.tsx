'use client';

import { useEffect, useRef, useState } from 'react';

/**
 * A muted looping demo that plays only on screen and never under reduced
 * motion. Kept as a tiny client island so the pages around it stay server
 * rendered.
 */
export function LoopVideo({
  name,
  label,
  controls = false,
}: {
  name: string;
  label: string;
  /** Show player controls even when motion is allowed. */
  controls?: boolean;
}) {
  const ref = useRef<HTMLVideoElement>(null);
  const [reduced, setReduced] = useState(false);

  useEffect(() => {
    const media = window.matchMedia('(prefers-reduced-motion: reduce)');
    setReduced(media.matches);
    const video = ref.current;
    if (!video || media.matches) return;
    const observer = new IntersectionObserver(([entry]) => {
      if (entry.isIntersecting) void video.play().catch(() => {});
      else video.pause();
    });
    observer.observe(video);
    return () => observer.disconnect();
  }, []);

  return (
    <video
      ref={ref}
      src={`/pocketllm-website/video/${name}.mp4`}
      poster={`/pocketllm-website/video/${name}-poster.webp`}
      muted
      loop
      playsInline
      preload="none"
      controls={controls || reduced}
      aria-label={label}
    />
  );
}
