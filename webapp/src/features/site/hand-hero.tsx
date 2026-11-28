'use client';

import { useEffect, useRef } from 'react';
import { mountHandHero } from './hand-hero-engine';

/**
 * The animated halftone hands behind the hero text. The engine draws to the
 * canvas, follows the pointer and lights up when a hand is clicked; this
 * component only mounts it and cleans up. `hintRef` is the small instruction
 * line that fades out after the first click.
 */
export function HandHero({ className }: { className?: string }) {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const hintRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    return mountHandHero(canvas, hintRef.current);
  }, []);

  return (
    <div className={className}>
      <div className="hands-canvas-layer">
        <canvas ref={canvasRef} className="hands-canvas" aria-hidden="true" />
      </div>
      <div className="hands-veil" aria-hidden="true" />
      <div ref={hintRef} className="hands-hint" aria-hidden="true">
        Move your cursor to guide the hands · Click a hand to light it up
      </div>
    </div>
  );
}
