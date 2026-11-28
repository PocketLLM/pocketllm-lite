/**
 * Halftone 3D hands for the home hero.
 *
 * Two forward-kinematics hands are rasterised into a depth buffer, lit with a
 * three-point rig and printed as a Bayer-dithered halftone. They loop through
 * a six-pose choreography, chase and catch the cursor with spring physics,
 * leave short motion trails, and change colour (ink → cosmic → fire) with a
 * shockwave and sparks when clicked.
 *
 * Kept as plain JavaScript and close to the original design file so the
 * motion stays exactly as designed. `mountHandHero` returns a destroy()
 * that removes every listener, observer and animation frame.
 */
export function mountHandHero(canvas, hintEl) {
  const CONFIG = {
    loopDurationSec: 11.5,
    desktopColGap: 5.5,
    desktopRowGap: 6.1,
    mobileColGap: 5.0,
    mobileRowGap: 5.6,
    trailDecay: 0.86,
    cameraParallax: true,
    cursorFollowStrength: 1.0,
    cursorCatchRadius: 0.42,
  };

  const ctx = canvas.getContext('2d', { alpha: true });
  if (!ctx) return () => {};

  // 4x4 Bayer dithering matrix for crisp stippled halftone transitions
  const BAYER_4X4 = new Float32Array([
    0 / 16, 8 / 16, 2 / 16, 10 / 16,
    12 / 16, 4 / 16, 14 / 16, 6 / 16,
    3 / 16, 11 / 16, 1 / 16, 9 / 16,
    15 / 16, 7 / 16, 13 / 16, 5 / 16,
  ]);

  // --- Math & fast noise ---
  function clamp(v, lo, hi) {
    return v < lo ? lo : v > hi ? hi : v;
  }
  function lerp(a, b, t) {
    return a + (b - a) * t;
  }
  function smoothstep(e0, e1, x) {
    const t = clamp((x - e0) / (e1 - e0), 0, 1);
    return t * t * (3 - 2 * t);
  }
  function smax(a, b, k) {
    if (k <= 0.0001) return a > b ? a : b;
    const h = clamp(0.5 + (0.5 * (b - a)) / k, 0, 1);
    return lerp(a, b, h) + k * h * (1 - h);
  }
  function smin(a, b, k) {
    if (k <= 0.0001) return a < b ? a : b;
    const h = clamp(0.5 + (0.5 * (b - a)) / k, 0, 1);
    return lerp(b, a, h) - k * h * (1 - h);
  }
  function hash2(ix, iy) {
    let n = Math.imul(ix, 374761393) + Math.imul(iy, 668265263);
    n = Math.imul(n ^ (n >>> 13), 1274126177);
    return ((n ^ (n >>> 16)) >>> 0) * 2.3283064365386963e-10;
  }
  function valueNoise(x, y) {
    const ix = Math.floor(x);
    const iy = Math.floor(y);
    const fx = x - ix;
    const fy = y - iy;
    const ux = fx * fx * (3 - 2 * fx);
    const uy = fy * fy * (3 - 2 * fy);
    const a = hash2(ix, iy);
    const b = hash2(ix + 1, iy);
    const c = hash2(ix, iy + 1);
    const d = hash2(ix + 1, iy + 1);
    return lerp(lerp(a, b, ux), lerp(c, d, ux), uy);
  }

  // =========================================================================
  // Gradient halftone dot atlases (0 = ink, 1 = cosmic, 2 = fire)
  // Rows = 16 gradient stops, cols = 24 dot weights
  // =========================================================================
  const ATLAS_LEVELS = 24;
  const GRAD_STOPS = 16;
  const ATLAS_CELL = 16;

  const PALETTES = {
    0: [
      [18, 18, 22],
      [22, 22, 28],
      [32, 32, 40],
    ],
    1: [
      [26, 20, 96],
      [49, 46, 188],
      [79, 70, 229],
      [124, 58, 237],
      [168, 85, 247],
      [56, 189, 248],
    ],
    2: [
      [124, 24, 14],
      [194, 56, 12],
      [234, 88, 12],
      [249, 115, 22],
      [245, 158, 11],
      [250, 204, 21],
    ],
  };

  function samplePaletteRGB(stops, t) {
    const clamped = clamp(t, 0, 1);
    const scaled = clamped * (stops.length - 1);
    const i0 = Math.floor(scaled);
    const i1 = Math.min(stops.length - 1, i0 + 1);
    const f = scaled - i0;
    const r = Math.round(lerp(stops[i0][0], stops[i1][0], f));
    const g = Math.round(lerp(stops[i0][1], stops[i1][1], f));
    const b = Math.round(lerp(stops[i0][2], stops[i1][2], f));
    return `rgb(${r},${g},${b})`;
  }

  const atlases = [null, null, null];
  let atlasDpr = 0;

  function buildAllAtlases(dprValue) {
    if (atlases[0] && atlasDpr === dprValue) return;
    atlasDpr = dprValue;
    for (let theme = 0; theme < 3; theme++) {
      const c = document.createElement('canvas');
      c.width = Math.ceil(ATLAS_LEVELS * ATLAS_CELL * dprValue);
      c.height = Math.ceil(GRAD_STOPS * ATLAS_CELL * dprValue);
      const actx = c.getContext('2d');
      actx.setTransform(dprValue, 0, 0, dprValue, 0, 0);
      actx.clearRect(0, 0, ATLAS_LEVELS * ATLAS_CELL, GRAD_STOPS * ATLAS_CELL);
      const stops = PALETTES[theme];
      for (let s = 0; s < GRAD_STOPS; s++) {
        const st = s / (GRAD_STOPS - 1);
        const color = samplePaletteRGB(stops, st);
        const cy = s * ATLAS_CELL + ATLAS_CELL * 0.5;
        actx.fillStyle = color;
        for (let i = 0; i < ATLAS_LEVELS; i++) {
          const lvl = (i + 1) / ATLAS_LEVELS;
          const cx = i * ATLAS_CELL + ATLAS_CELL * 0.5;
          const rx = lerp(0.68, 2.52, Math.pow(lvl, 0.87));
          const ry = lerp(0.64, 1.92, Math.pow(lvl, 0.91));
          const alpha = lvl < 0.16 ? lerp(0.42, 0.94, lvl / 0.16) : 0.96;
          actx.globalAlpha = alpha;
          actx.beginPath();
          actx.ellipse(cx, cy, rx, ry, 0, 0, Math.PI * 2);
          actx.fill();
        }
      }
      actx.globalAlpha = 1;
      atlases[theme] = c;
    }
  }

  // =========================================================================
  // Per-hand physics, theme ignition and sparks
  // =========================================================================
  function createHandState(cycleOrder) {
    return {
      cycleOrder,
      cycleIdx: 0,
      theme: 0,
      prevTheme: 0,
      waveOriginX: 0,
      waveOriginY: 0,
      waveAge: 99,
      grabPulse: 0,
      ox: 0, oy: 0, oz: 0,
      vx: 0, vy: 0, vz: 0,
      dPitch: 0, dYaw: 0, dRoll: 0,
      catchAmt: 0,
      anticipation: 0,
      hoverGlow: 0,
      palmScreenX: 0,
      palmScreenY: 0,
      tipScreenX: 0,
      tipScreenY: 0,
    };
  }

  // Left hand first click -> cosmic; right hand first click -> fire.
  const leftState = createHandState([0, 1, 2]);
  const rightState = createHandState([0, 2, 1]);

  const shockwaves = [];
  const sparks = [];

  function spawnBurstSparks(x, y, theme, count) {
    for (let i = 0; i < count; i++) {
      const ang = (Math.PI * 2 * i) / count + (Math.random() - 0.5) * 0.4;
      const speed = 55 + Math.random() * 145;
      sparks.push({
        x,
        y,
        vx: Math.cos(ang) * speed,
        vy: Math.sin(ang) * speed - (theme === 2 ? 45 : 15),
        age: 0,
        maxAge: 0.55 + Math.random() * 0.55,
        theme,
        size: 1.5 + Math.random() * 2.2,
      });
    }
  }

  function spawnAmbientEmber(handState) {
    if (handState.theme === 0 || sparks.length > 75) return;
    const isFire = handState.theme === 2;
    const bx = lerp(handState.palmScreenX, handState.tipScreenX, 0.3 + Math.random() * 0.7);
    const by = lerp(handState.palmScreenY, handState.tipScreenY, 0.3 + Math.random() * 0.7);
    sparks.push({
      x: bx + (Math.random() - 0.5) * 58,
      y: by + (Math.random() - 0.5) * 44,
      vx: (Math.random() - 0.5) * (isFire ? 28 : 42),
      vy: isFire ? -(35 + Math.random() * 55) : (Math.random() - 0.55) * 40,
      age: 0,
      maxAge: 0.6 + Math.random() * 0.6,
      theme: handState.theme,
      size: 1.2 + Math.random() * 1.9,
    });
  }

  // =========================================================================
  // Six-pose cyclic hand choreography
  // =========================================================================
  const KEYFRAMES = [
    {
      t: 0.0,
      left: {
        wx: -0.57, wy: -0.04, wz: 0.04, roll: -0.22, pitch: 0.09, yaw: -0.10,
        armPitch: -0.34, armYaw: -0.16, scale: 0.355, presence: 1.0, spread: 0.74,
        fingers: [[0.06, 0.14, 0.10], [0.26, 0.36, 0.24], [0.48, 0.56, 0.38], [0.68, 0.72, 0.44]],
        thumb: [0.84, 0.18, 0.28, 0.18],
      },
      right: {
        wx: 0.57, wy: -0.07, wz: 0.03, roll: -0.20, pitch: -0.03, yaw: -0.08,
        armPitch: 0.06, armYaw: -0.14, scale: 0.355, presence: 1.0, spread: 0.78,
        fingers: [[0.08, 0.15, 0.12], [0.30, 0.40, 0.28], [0.52, 0.62, 0.40], [0.72, 0.76, 0.46]],
        thumb: [1.02, 0.24, 0.36, 0.24],
      },
    },
    {
      t: 0.17,
      left: {
        wx: -0.515, wy: -0.025, wz: 0.09, roll: -0.14, pitch: 0.04, yaw: -0.16,
        armPitch: -0.28, armYaw: -0.12, scale: 0.362, presence: 1.0, spread: 0.88,
        fingers: [[0.02, 0.10, 0.12], [0.20, 0.30, 0.22], [0.42, 0.50, 0.34], [0.62, 0.65, 0.40]],
        thumb: [0.76, 0.12, 0.22, 0.14],
      },
      right: {
        wx: 0.518, wy: -0.055, wz: 0.08, roll: -0.12, pitch: -0.01, yaw: -0.14,
        armPitch: 0.04, armYaw: -0.12, scale: 0.362, presence: 1.0, spread: 0.90,
        fingers: [[0.04, 0.11, 0.12], [0.24, 0.34, 0.24], [0.46, 0.56, 0.36], [0.66, 0.70, 0.42]],
        thumb: [0.95, 0.18, 0.32, 0.20],
      },
    },
    {
      t: 0.35,
      left: {
        wx: -0.58, wy: -0.11, wz: 0.14, roll: 0.96, pitch: 0.32, yaw: -0.26,
        armPitch: -0.44, armYaw: -0.20, scale: 0.376, presence: 1.0, spread: 1.45,
        fingers: [[-0.08, 0.12, 0.08], [-0.04, 0.16, 0.10], [0.06, 0.24, 0.16], [0.18, 0.32, 0.22]],
        thumb: [0.62, 0.42, 0.14, 0.08],
      },
      right: {
        wx: 0.70, wy: -0.13, wz: -0.12, roll: -0.52, pitch: -0.20, yaw: 0.22,
        armPitch: 0.14, armYaw: 0.08, scale: 0.338, presence: 0.42, spread: 0.50,
        fingers: [[0.42, 0.58, 0.40], [0.54, 0.70, 0.46], [0.66, 0.80, 0.50], [0.76, 0.86, 0.52]],
        thumb: [0.68, -0.08, 0.42, 0.30],
      },
    },
    {
      t: 0.55,
      left: {
        wx: -0.44, wy: -0.20, wz: 0.06, roll: 0.34, pitch: -0.12, yaw: 0.16,
        armPitch: -0.14, armYaw: 0.06, scale: 0.36, presence: 0.95, spread: 1.12,
        fingers: [[0.14, 0.26, 0.18], [0.24, 0.38, 0.26], [0.38, 0.48, 0.34], [0.52, 0.58, 0.38]],
        thumb: [0.74, 0.28, 0.24, 0.16],
      },
      right: {
        wx: 0.49, wy: -0.13, wz: 0.15, roll: 0.86, pitch: 0.25, yaw: -0.24,
        armPitch: -0.16, armYaw: -0.18, scale: 0.374, presence: 0.98, spread: 1.38,
        fingers: [[-0.06, 0.14, 0.10], [0.02, 0.20, 0.14], [0.14, 0.30, 0.20], [0.26, 0.38, 0.26]],
        thumb: [0.68, 0.38, 0.18, 0.12],
      },
    },
    {
      t: 0.75,
      left: {
        wx: -0.60, wy: -0.09, wz: -0.02, roll: -0.44, pitch: 0.20, yaw: -0.18,
        armPitch: -0.38, armYaw: -0.14, scale: 0.352, presence: 0.98, spread: 0.56,
        fingers: [[0.34, 0.52, 0.36], [0.46, 0.64, 0.44], [0.60, 0.74, 0.48], [0.74, 0.84, 0.52]],
        thumb: [0.70, 0.04, 0.40, 0.26],
      },
      right: {
        wx: 0.60, wy: -0.12, wz: 0.02, roll: -0.40, pitch: 0.14, yaw: -0.16,
        armPitch: 0.12, armYaw: -0.12, scale: 0.352, presence: 0.98, spread: 0.60,
        fingers: [[0.32, 0.50, 0.34], [0.44, 0.62, 0.42], [0.58, 0.72, 0.46], [0.72, 0.82, 0.50]],
        thumb: [0.84, 0.08, 0.44, 0.28],
      },
    },
    {
      t: 0.89,
      left: {
        wx: -0.585, wy: -0.055, wz: 0.02, roll: -0.30, pitch: 0.14, yaw: -0.12,
        armPitch: -0.36, armYaw: -0.16, scale: 0.354, presence: 1.0, spread: 0.68,
        fingers: [[0.10, 0.18, 0.14], [0.34, 0.46, 0.32], [0.56, 0.66, 0.44], [0.74, 0.80, 0.48]],
        thumb: [0.82, 0.14, 0.34, 0.22],
      },
      right: {
        wx: 0.585, wy: -0.085, wz: 0.02, roll: -0.28, pitch: 0.02, yaw: -0.10,
        armPitch: 0.08, armYaw: -0.14, scale: 0.354, presence: 1.0, spread: 0.72,
        fingers: [[0.12, 0.20, 0.16], [0.36, 0.48, 0.34], [0.58, 0.68, 0.44], [0.76, 0.82, 0.48]],
        thumb: [0.98, 0.20, 0.40, 0.26],
      },
    },
  ];

  function catmullRom(p0, p1, p2, p3, u) {
    const u2 = u * u;
    const u3 = u2 * u;
    return (
      0.5 *
      (2 * p1 +
        (-p0 + p2) * u +
        (2 * p0 - 5 * p1 + 4 * p2 - p3) * u2 +
        (-p0 + 3 * p1 - 3 * p2 + p3) * u3)
    );
  }

  function interpolateHandPose(h0, h1, h2, h3, u, tGlobal, phaseOffset) {
    const cr = (k) => catmullRom(h0[k], h1[k], h2[k], h3[k], u);
    const w = tGlobal * Math.PI * 2 + phaseOffset;
    const breathY = Math.sin(w) * 0.008;
    const breathRoll = Math.sin(w * 2) * 0.024;

    const fingers = [];
    for (let f = 0; f < 4; f++) {
      const fw = w * 2 - f * 0.65;
      fingers.push([
        catmullRom(h0.fingers[f][0], h1.fingers[f][0], h2.fingers[f][0], h3.fingers[f][0], u) + Math.sin(fw) * 0.030,
        catmullRom(h0.fingers[f][1], h1.fingers[f][1], h2.fingers[f][1], h3.fingers[f][1], u) + Math.sin(fw - 0.5) * 0.042,
        catmullRom(h0.fingers[f][2], h1.fingers[f][2], h2.fingers[f][2], h3.fingers[f][2], u) + Math.sin(fw - 1.0) * 0.032,
      ]);
    }

    const thumb = [
      catmullRom(h0.thumb[0], h1.thumb[0], h2.thumb[0], h3.thumb[0], u) + Math.sin(w * 2 + 0.8) * 0.026,
      catmullRom(h0.thumb[1], h1.thumb[1], h2.thumb[1], h3.thumb[1], u),
      catmullRom(h0.thumb[2], h1.thumb[2], h2.thumb[2], h3.thumb[2], u) + Math.cos(w * 2) * 0.022,
      catmullRom(h0.thumb[3], h1.thumb[3], h2.thumb[3], h3.thumb[3], u),
    ];

    return {
      wx: cr('wx'),
      wy: cr('wy') + breathY,
      wz: cr('wz'),
      roll: cr('roll') + breathRoll,
      pitch: cr('pitch') + Math.cos(w) * 0.016,
      yaw: cr('yaw'),
      armPitch: cr('armPitch'),
      armYaw: cr('armYaw'),
      scale: cr('scale'),
      presence: clamp(cr('presence'), 0, 1),
      spread: cr('spread'),
      fingers,
      thumb,
    };
  }

  function sampleChoreography(t) {
    const n = KEYFRAMES.length;
    let idx = 0;
    for (let i = 0; i < n; i++) {
      const nextT = i === n - 1 ? 1.0 : KEYFRAMES[i + 1].t;
      if (t >= KEYFRAMES[i].t && t <= nextT) {
        idx = i;
        break;
      }
    }
    const tStart = KEYFRAMES[idx].t;
    const tEnd = idx === n - 1 ? 1.0 : KEYFRAMES[idx + 1].t;
    const localU = clamp((t - tStart) / Math.max(1e-5, tEnd - tStart), 0, 1);
    const k0 = KEYFRAMES[(idx - 1 + n) % n];
    const k1 = KEYFRAMES[idx];
    const k2 = KEYFRAMES[(idx + 1) % n];
    const k3 = KEYFRAMES[(idx + 2) % n];
    return {
      left: interpolateHandPose(k0.left, k1.left, k2.left, k3.left, localU, t, 0),
      right: interpolateHandPose(k0.right, k1.right, k2.right, k3.right, localU, t, Math.PI * 0.45),
    };
  }

  // =========================================================================
  // Spring-damper cursor following, aiming and catching
  // =========================================================================
  function applyCursorBehavior(pose, state, side, dt, curWorldX, curWorldY, isActive, isDown) {
    const mirrorX = side < 0 ? 1 : -1;
    const reachAnchorX = pose.wx + mirrorX * pose.scale * 0.85;
    const reachAnchorY = pose.wy;

    let targetOx = 0;
    let targetOy = 0;
    let targetOz = 0;
    let targetPitch = 0;
    let targetYaw = 0;
    let targetRoll = 0;
    let targetCatch = 0;
    let targetAntic = 0;

    if (isActive && CONFIG.cursorFollowStrength > 0) {
      const dx = curWorldX - reachAnchorX;
      const dy = curWorldY - reachAnchorY;
      const dist = Math.hypot(dx, dy);
      const sideAffinity = side < 0
        ? smoothstep(0.55, -0.20, curWorldX)
        : smoothstep(-0.55, 0.20, curWorldX);
      const prox = smoothstep(1.35, 0.08, dist);
      const pull = clamp(prox * (0.35 + 0.65 * sideAffinity) * CONFIG.cursorFollowStrength, 0, 1);

      const maxShiftX = 0.24;
      const maxShiftY = 0.22;
      targetOx = clamp(dx * 0.46, -maxShiftX, maxShiftX) * pull;
      targetOy = clamp(dy * 0.46, -maxShiftY, maxShiftY) * pull;
      targetOz = pull * 0.14;

      const aimX = Math.max(0.18, Math.abs(dx) + 0.32);
      const rawPitch = Math.atan2(dy, aimX);
      targetPitch = clamp(rawPitch, -0.52, 0.55) * pull;
      targetYaw = clamp(-dx * mirrorX * 0.35, -0.35, 0.35) * pull;
      targetRoll = clamp((dy < 0 ? 0.38 : -0.18) * pull + (isDown ? 0.35 * pull : 0), -0.45, 0.65);

      targetAntic = smoothstep(0.75, 0.30, dist) * (1.0 - smoothstep(0.28, 0.12, dist)) * pull;
      const closeCatch = smoothstep(CONFIG.cursorCatchRadius, 0.09, dist) * (0.45 + 0.55 * sideAffinity);
      targetCatch = clamp(closeCatch + (isDown ? pull * 0.65 : 0), 0, 1);

      pose.presence = Math.max(pose.presence, pull * 0.92);
    }

    const stiffness = 36.0;
    const damping = 9.2;
    const stepDt = Math.min(dt, 0.04);

    state.vx += ((targetOx - state.ox) * stiffness - state.vx * damping) * stepDt;
    state.vy += ((targetOy - state.oy) * stiffness - state.vy * damping) * stepDt;
    state.vz += ((targetOz - state.oz) * stiffness - state.vz * damping) * stepDt;
    state.ox += state.vx * stepDt;
    state.oy += state.vy * stepDt;
    state.oz += state.vz * stepDt;

    const rotEase = 1 - Math.exp(-8.5 * stepDt);
    state.dPitch += (targetPitch - state.dPitch) * rotEase;
    state.dYaw += (targetYaw - state.dYaw) * rotEase;
    state.dRoll += (targetRoll - state.dRoll) * rotEase;
    state.catchAmt += (targetCatch - state.catchAmt) * (1 - Math.exp(-9.0 * stepDt));
    state.anticipation += (targetAntic - state.anticipation) * (1 - Math.exp(-7.5 * stepDt));
    state.grabPulse = Math.max(0, state.grabPulse - stepDt * 2.4);
    state.waveAge += stepDt;

    pose.wx += state.ox;
    pose.wy += state.oy;
    pose.wz += state.oz;
    pose.pitch += state.dPitch;
    pose.yaw += state.dYaw;
    pose.roll += state.dRoll;
    pose.armPitch += state.dPitch * 0.42;

    const grab = clamp(state.catchAmt + state.grabPulse * 0.85, 0, 1.15);
    pose.spread = clamp(pose.spread + state.anticipation * 0.55 - grab * 0.25, 0.35, 1.85);

    for (let f = 0; f < 4; f++) {
      const fingerWeight = f === 0 ? 0.95 : f === 1 ? 1.05 : f === 2 ? 1.12 : 1.18;
      const openBias = state.anticipation * 0.22;
      pose.fingers[f][0] = clamp(pose.fingers[f][0] - openBias + grab * 0.52 * fingerWeight, -0.18, 1.15);
      pose.fingers[f][1] = clamp(pose.fingers[f][1] - openBias * 0.8 + grab * 0.68 * fingerWeight, 0.04, 1.35);
      pose.fingers[f][2] = clamp(pose.fingers[f][2] - openBias * 0.6 + grab * 0.50 * fingerWeight, 0.04, 1.05);
    }

    pose.thumb[0] = clamp(pose.thumb[0] - grab * 0.28 + state.anticipation * 0.14, 0.35, 1.15);
    pose.thumb[1] = clamp(pose.thumb[1] + grab * 0.34, -0.25, 0.72);
    pose.thumb[2] = clamp(pose.thumb[2] + grab * 0.42, 0.06, 0.95);
    pose.thumb[3] = clamp(pose.thumb[3] + grab * 0.36, 0.06, 0.88);
  }

  // =========================================================================
  // Forward-kinematics hand geometry
  // Prim: [ax, ay, az, bx, by, bz, rA, rB, smoothK, groupId, pres, gradPosA, gradPosB]
  // =========================================================================
  function makeTransform(pose, side, camYaw, camPitch) {
    const cR = Math.cos(pose.roll), sR = Math.sin(pose.roll);
    const cP = Math.cos(pose.pitch), sP = Math.sin(pose.pitch);
    const cY = Math.cos(pose.yaw), sY = Math.sin(pose.yaw);
    const cCY = Math.cos(camYaw), sCY = Math.sin(camYaw);
    const cCP = Math.cos(camPitch), sCP = Math.sin(camPitch);
    const sc = pose.scale;
    const mirrorX = side < 0 ? 1 : -1;

    return function toWorld(lx, ly, lz) {
      const y1 = ly * cR - lz * sR;
      const z1 = ly * sR + lz * cR;
      const x1 = lx;
      const x2 = x1 * cP - y1 * sP;
      const y2 = x1 * sP + y1 * cP;
      const z2 = z1;
      const x3 = x2 * cY + z2 * sY;
      const y3 = y2;
      const z3 = -x2 * sY + z2 * cY;
      const wx = pose.wx + x3 * sc * mirrorX;
      const wy = pose.wy + y3 * sc;
      const wz = pose.wz + z3 * sc;
      const cx = wx * cCY + wz * sCY;
      const cz1 = -wx * sCY + wz * cCY;
      const cy = wy * cCP - cz1 * sCP;
      const cz = wy * sCP + cz1 * cCP;
      return [cx, cy, cz];
    };
  }

  function buildHand3D(pose, side, state, camYaw, camPitch, centerX, centerY, isoScale, outPrims) {
    if (pose.presence <= 0.01) return;

    const xf = makeTransform(pose, side, camYaw, camPitch);
    const sc = pose.scale;
    const pres = pose.presence;
    const baseGroup = side < 0 ? 0 : 10;

    const armPose = {
      wx: pose.wx,
      wy: pose.wy,
      wz: pose.wz,
      roll: pose.roll * 0.56,
      pitch: pose.armPitch,
      yaw: pose.armYaw,
      scale: sc,
    };
    const xfArm = makeTransform(armPose, side, camYaw, camPitch);

    const pushSeg = (fn, a, b, rA, rB, smoothK, groupOffset, gA, gB) => {
      const wa = fn(a[0], a[1], a[2]);
      const wb = fn(b[0], b[1], b[2]);
      outPrims.push([
        wa[0], wa[1], wa[2],
        wb[0], wb[1], wb[2],
        rA * sc, rB * sc,
        smoothK * sc,
        baseGroup + groupOffset,
        pres,
        gA,
        gB,
      ]);
    };

    // 1. Forearm, flexor tendon, wrist styloid
    pushSeg(xfArm, [-1.92, 0.012, 0.058], [-0.56, 0.010, 0.050], 0.210, 0.132, 0.068, 0, 0.0, 0.14);
    pushSeg(xfArm, [-1.92, -0.012, -0.062], [-0.56, -0.010, -0.052], 0.198, 0.124, 0.068, 0, 0.0, 0.14);
    pushSeg(xfArm, [-0.58, 0.008, 0.050], [0.02, 0.006, 0.044], 0.132, 0.098, 0.054, 0, 0.14, 0.28);
    pushSeg(xfArm, [-0.58, -0.008, -0.052], [0.02, -0.006, -0.048], 0.124, 0.092, 0.054, 0, 0.14, 0.28);
    pushSeg(xfArm, [-0.55, -0.072, 0.005], [-0.02, -0.064, 0.004], 0.042, 0.030, 0.024, 0, 0.14, 0.28);
    pushSeg(xf, [-0.03, 0.062, -0.108], [-0.01, 0.056, -0.106], 0.048, 0.042, 0.026, 0, 0.28, 0.30);

    // 2. Arched palm, extensor tendons, muscle cushions
    const mcps = [
      [0.528, 0.024, 0.160],
      [0.555, 0.036, 0.052],
      [0.508, 0.020, -0.056],
      [0.442, -0.006, -0.154],
    ];
    const wristBases = [
      [0.01, 0.006, 0.088],
      [0.01, 0.014, 0.026],
      [0.01, 0.006, -0.036],
      [0.01, -0.010, -0.096],
    ];
    for (let i = 0; i < 4; i++) {
      pushSeg(xf, wristBases[i], mcps[i], 0.086, 0.062, 0.048, 0, 0.28, 0.56);
      const tStart = [wristBases[i][0] + 0.06, wristBases[i][1] + 0.066, wristBases[i][2]];
      const tEnd = [mcps[i][0] - 0.01, mcps[i][1] + 0.046, mcps[i][2]];
      pushSeg(xf, tStart, tEnd, 0.028, 0.024, 0.016, 0, 0.32, 0.58);
      pushSeg(
        xf,
        [mcps[i][0], mcps[i][1] + 0.022, mcps[i][2]],
        [mcps[i][0] + 0.01, mcps[i][1] + 0.018, mcps[i][2]],
        0.048 - i * 0.003,
        0.046 - i * 0.003,
        0.016,
        0,
        0.56,
        0.58
      );
    }
    pushSeg(xf, [0.47, -0.022, 0.145], [0.41, -0.034, -0.140], 0.068, 0.058, 0.046, 0, 0.48, 0.52);
    pushSeg(xf, [0.06, -0.040, 0.084], [0.26, -0.090, 0.192], 0.106, 0.084, 0.050, 0, 0.32, 0.48);
    pushSeg(xf, [0.16, -0.064, 0.052], [0.34, -0.068, 0.145], 0.072, 0.056, 0.042, 0, 0.38, 0.50);
    pushSeg(xf, [0.05, -0.044, -0.108], [0.37, -0.040, -0.168], 0.084, 0.068, 0.046, 0, 0.32, 0.50);

    // 3. Four three-phalanx fingers
    const fingerSpecs = [
      { len: [0.278, 0.178, 0.135], rad: [0.057, 0.047, 0.039, 0.026], baseSplay: 0.11 },
      { len: [0.308, 0.198, 0.144], rad: [0.058, 0.048, 0.040, 0.027], baseSplay: 0.02 },
      { len: [0.276, 0.176, 0.132], rad: [0.053, 0.044, 0.037, 0.025], baseSplay: -0.08 },
      { len: [0.218, 0.138, 0.112], rad: [0.045, 0.038, 0.032, 0.022], baseSplay: -0.18 },
    ];

    let indexTipWorld = null;
    for (let f = 0; f < 4; f++) {
      const spec = fingerSpecs[f];
      const [mcpC, pipC, dipC] = pose.fingers[f];
      const splay = spec.baseSplay * pose.spread;
      const cSp = Math.cos(splay);
      const sSp = Math.sin(splay);

      const p0 = mcps[f];
      const a1 = -mcpC;
      const p1 = [
        p0[0] + Math.cos(a1) * cSp * spec.len[0],
        p0[1] + Math.sin(a1) * spec.len[0],
        p0[2] + Math.cos(a1) * sSp * spec.len[0],
      ];
      const a2 = a1 - pipC;
      const p2 = [
        p1[0] + Math.cos(a2) * cSp * spec.len[1],
        p1[1] + Math.sin(a2) * spec.len[1],
        p1[2] + Math.cos(a2) * sSp * spec.len[1],
      ];
      const a3 = a2 - dipC;
      const p3 = [
        p2[0] + Math.cos(a3) * cSp * spec.len[2],
        p2[1] + Math.sin(a3) * spec.len[2],
        p2[2] + Math.cos(a3) * sSp * spec.len[2],
      ];

      const gid = f + 1;
      pushSeg(xf, p0, p1, spec.rad[0], spec.rad[1], 0.015, gid, 0.56, 0.72);
      pushSeg(xf, p1, [p1[0], p1[1] + 0.008, p1[2]], spec.rad[1] * 1.07, spec.rad[1] * 1.05, 0.010, gid, 0.72, 0.73);
      pushSeg(xf, p1, p2, spec.rad[1], spec.rad[2], 0.013, gid, 0.72, 0.86);
      pushSeg(xf, p2, p3, spec.rad[2], spec.rad[3], 0.011, gid, 0.86, 1.0);

      if (f === 0) indexTipWorld = xf(p3[0], p3[1], p3[2]);
    }

    // 4. Opposable thumb
    const [abduct, swing, tMcpC, tIpC] = pose.thumb;
    const t0 = [0.09, -0.052, 0.136];
    const thDir = (downAng, swAng) => {
      const cd = Math.cos(downAng);
      return [cd * Math.cos(swAng), -Math.sin(downAng), cd * Math.sin(swAng)];
    };
    const d1 = thDir(abduct, swing);
    const t1 = [t0[0] + d1[0] * 0.23, t0[1] + d1[1] * 0.23, t0[2] + d1[2] * 0.23];
    const d2 = thDir(abduct - tMcpC, swing - 0.22);
    const t2 = [t1[0] + d2[0] * 0.198, t1[1] + d2[1] * 0.198, t1[2] + d2[2] * 0.198];
    const d3 = thDir(abduct - tMcpC - tIpC, swing - 0.38);
    const t3 = [t2[0] + d3[0] * 0.158, t2[1] + d3[1] * 0.158, t2[2] + d3[2] * 0.158];

    pushSeg(xf, t0, t1, 0.082, 0.062, 0.036, 0, 0.42, 0.62);
    pushSeg(xf, t1, t2, 0.061, 0.050, 0.015, 5, 0.62, 0.82);
    pushSeg(xf, t2, t3, 0.049, 0.033, 0.012, 5, 0.82, 1.0);

    // Projected palm and fingertip, for embers
    const camDist = 2.65;
    const palmW = xf(0.32, 0.0, 0.02);
    const psP = camDist / Math.max(0.4, camDist - palmW[2]);
    state.palmScreenX = centerX + palmW[0] * psP * isoScale;
    state.palmScreenY = centerY - palmW[1] * psP * isoScale;
    if (indexTipWorld) {
      const psT = camDist / Math.max(0.4, camDist - indexTipWorld[2]);
      state.tipScreenX = centerX + indexTipWorld[0] * psT * isoScale;
      state.tipScreenY = centerY - indexTipWorld[1] * psT * isoScale;
    }
  }

  // =========================================================================
  // Depth, group, luminance, gradient and trail buffers
  // =========================================================================
  let cols = 0;
  let rows = 0;
  let zBuf = new Float32Array(0);
  let sdfBuf = new Float32Array(0);
  let grpBuf = new Uint8Array(0);
  let presBuf = new Float32Array(0);
  let gradPosBuf = new Float32Array(0);
  let lumBuf = new Float32Array(0);
  let inkBuf = new Float32Array(0);
  let handIdBuf = new Uint8Array(0);
  let trailBuf = new Float32Array(0);
  let trailHandBuf = new Uint8Array(0);
  let trailGradBuf = new Float32Array(0);

  function ensureBuffers(c, r) {
    const size = c * r;
    if (zBuf.length !== size) {
      zBuf = new Float32Array(size);
      sdfBuf = new Float32Array(size);
      grpBuf = new Uint8Array(size);
      presBuf = new Float32Array(size);
      gradPosBuf = new Float32Array(size);
      lumBuf = new Float32Array(size);
      inkBuf = new Float32Array(size);
      handIdBuf = new Uint8Array(size);
      trailBuf = new Float32Array(size);
      trailHandBuf = new Uint8Array(size);
      trailGradBuf = new Float32Array(size);
    }
  }

  function canSmoothBlend(gA, gB) {
    if (gA === gB) return true;
    if (gA === 0 && gB >= 1 && gB <= 5) return true;
    if (gB === 0 && gA >= 1 && gA <= 5) return true;
    if (gA === 10 && gB >= 11 && gB <= 15) return true;
    if (gB === 10 && gA >= 11 && gA <= 15) return true;
    return false;
  }

  function rasterize3DHands(prims, colGap, rowGap, offsetX, offsetY, centerX, centerY, isoScale, t) {
    zBuf.fill(-10.0);
    sdfBuf.fill(10.0);
    grpBuf.fill(255);
    presBuf.fill(0);
    gradPosBuf.fill(0);
    lumBuf.fill(0);
    inkBuf.fill(0);
    handIdBuf.fill(0);

    const camDist = 2.65;
    const invScale = 1 / isoScale;
    const du = colGap * invScale;
    const dv = rowGap * invScale;

    for (let p = 0; p < prims.length; p++) {
      const pr = prims[p];
      const ax = pr[0], ay = pr[1], az = pr[2];
      const bx = pr[3], by = pr[4], bz = pr[5];
      const rA = pr[6], rB = pr[7];
      const kSmooth = pr[8];
      const grp = pr[9];
      const pres = pr[10];
      const gPosA = pr[11];
      const gPosB = pr[12];

      const pScaleA = camDist / Math.max(0.4, camDist - az);
      const pScaleB = camDist / Math.max(0.4, camDist - bz);
      const sax = ax * pScaleA;
      const say = -ay * pScaleA;
      const sbx = bx * pScaleB;
      const sby = -by * pScaleB;
      const srA = rA * pScaleA;
      const srB = rB * pScaleB;

      const pad = Math.max(srA, srB) + kSmooth + 0.015;
      const minU = Math.min(sax, sbx) - pad;
      const maxU = Math.max(sax, sbx) + pad;
      const minV = Math.min(say, sby) - pad;
      const maxV = Math.max(say, sby) + pad;

      const cMin = Math.max(0, Math.floor((centerX + minU * isoScale - offsetX) / colGap));
      const cMax = Math.min(cols - 1, Math.ceil((centerX + maxU * isoScale - offsetX) / colGap));
      const rMin = Math.max(0, Math.floor((centerY + minV * isoScale - offsetY) / rowGap));
      const rMax = Math.min(rows - 1, Math.ceil((centerY + maxV * isoScale - offsetY) / rowGap));

      const bax = sbx - sax;
      const bay = sby - say;
      const baz = bz - az;
      const segLen2 = bax * bax + bay * bay;
      const invSegLen2 = segLen2 > 1e-8 ? 1 / segLen2 : 0;
      const isPalm = grp === 0 || grp === 10;

      for (let r = rMin; r <= rMax; r++) {
        const v = (offsetY + r * rowGap - centerY) * invScale;
        const pay = v - say;
        const rowOff = r * cols;

        for (let c = cMin; c <= cMax; c++) {
          const u = (offsetX + c * colGap - centerX) * invScale;
          const pax = u - sax;

          let h = invSegLen2 > 0 ? (pax * bax + pay * bay) * invSegLen2 : 0;
          if (h < 0) h = 0;
          else if (h > 1) h = 1;

          const dx = pax - bax * h;
          const dy = pay - bay * h;
          const d2 = dx * dx + dy * dy;
          const rad = srA + (srB - srA) * h;
          const d = Math.sqrt(d2);
          const sd = d - rad;
          if (sd > kSmooth + 0.014) continue;

          const cz = az + baz * h;
          const zVal = d < rad ? cz + Math.sqrt(Math.max(0, rad * rad - d2)) : cz - (d - rad) * 1.55;

          const idx = rowOff + c;
          const prevG = grpBuf[idx];
          const gPos = gPosA + (gPosB - gPosA) * h;

          if (prevG === 255) {
            zBuf[idx] = zVal;
            sdfBuf[idx] = sd;
            grpBuf[idx] = grp;
            presBuf[idx] = pres;
            gradPosBuf[idx] = gPos;
          } else if (canSmoothBlend(prevG, grp)) {
            const blendK = isPalm && (prevG === 0 || prevG === 10) ? kSmooth : Math.min(kSmooth, 0.010);
            const prevZ = zBuf[idx];
            zBuf[idx] = smax(prevZ, zVal, blendK);
            sdfBuf[idx] = smin(sdfBuf[idx], sd, isPalm ? 0.014 : 0.004);
            if (zVal > prevZ) {
              grpBuf[idx] = grp;
              presBuf[idx] = pres;
              gradPosBuf[idx] = gPos;
            }
          } else if (zVal > zBuf[idx] && sd <= 0.008) {
            zBuf[idx] = zVal;
            sdfBuf[idx] = sd;
            grpBuf[idx] = grp;
            presBuf[idx] = pres;
            gradPosBuf[idx] = gPos;
          }
        }
      }
    }

    // Three-point lighting, rim fill, crease occlusion
    const lx = -0.25, ly = -0.82, lz = 0.52;
    const hx = lx, hy = ly, hz = lz + 1.0;
    const hInv = 1 / Math.hypot(hx, hy, hz);
    const hnx = hx * hInv, hny = hy * hInv, hnz = hz * hInv;
    const fx = 0.45, fy = 0.65, fz = 0.61;
    const inv2Du = 1 / (2 * du);
    const inv2Dv = 1 / (2 * dv);

    for (let r = 1; r < rows - 1; r++) {
      const rowOff = r * cols;
      const v = (offsetY + r * rowGap - centerY) * invScale;

      for (let c = 1; c < cols - 1; c++) {
        const idx = rowOff + c;
        const sd = sdfBuf[idx];
        if (sd > 0.007) continue;

        const u = (offsetX + c * colGap - centerX) * invScale;
        const grp = grpBuf[idx];
        const pres = presBuf[idx];
        const zC = zBuf[idx];
        const zL = zBuf[idx - 1];
        const zR = zBuf[idx + 1];
        const zU = zBuf[idx - cols];
        const zD = zBuf[idx + cols];

        const clampN = (zn, gn) => {
          if (zn <= -9.0) return zC - 0.022;
          if (!canSmoothBlend(grp, gn) && Math.abs(zn - zC) > 0.03) return zC - 0.016;
          return zn;
        };

        const dzdx = (clampN(zR, grpBuf[idx + 1]) - clampN(zL, grpBuf[idx - 1])) * inv2Du;
        const dzdy = (clampN(zD, grpBuf[idx + cols]) - clampN(zU, grpBuf[idx - cols])) * inv2Dv;

        const nLen = Math.hypot(-dzdx, -dzdy, 1.0);
        const nx = -dzdx / nLen;
        const ny = -dzdy / nLen;
        const nz = 1.0 / nLen;

        const diffKey = Math.max(0, nx * lx + ny * ly + nz * lz);
        const diffFill = Math.max(0, nx * fx + ny * fy + nz * fz) * 0.16;
        const ndh = Math.max(0, nx * hnx + ny * hny + nz * hnz);
        const spec = Math.pow(ndh, 11) * 0.38;

        let occ = 0;
        if (zL > zC + 0.004) occ += Math.min(0.06, zL - zC);
        if (zR > zC + 0.004) occ += Math.min(0.06, zR - zC);
        if (zU > zC + 0.004) occ += Math.min(0.06, zU - zC);
        if (zD > zC + 0.004) occ += Math.min(0.06, zD - zC);
        const creaseAO = clamp(occ * 14.5, 0, 1);

        const fresnel = Math.pow(1.0 - clamp(nz, 0, 1), 1.55);
        const micro = (valueNoise(u * 32 + 7.1, v * 32 - 3.9) - 0.5) * 0.08;

        const lum = clamp(0.10 + 0.76 * diffKey + diffFill + spec - 0.42 * creaseAO + micro, 0, 1);
        const ink = clamp((1.0 - lum) * 1.24 + fresnel * 0.28, 0.06, 1.0);
        const edgeMask = 1.0 - smoothstep(-0.002, 0.0065, sd);

        let dissolve = 1.0;
        if (pres < 0.99) {
          const dn = valueNoise(u * 14 + t * 3.2, v * 14 - t * 1.8);
          const th = (1.0 - pres) * 1.25;
          dissolve = smoothstep(th - 0.32, th + 0.22, dn * 0.75 + 0.28);
        }

        const finalInk = ink * edgeMask * dissolve;
        if (finalInk > 0.01) {
          inkBuf[idx] = finalInk;
          lumBuf[idx] = lum;
          handIdBuf[idx] = grp < 10 ? 1 : 2;
        }
      }
    }
  }

  // =========================================================================
  // Pointer, hover hit-testing, click to ignite
  // =========================================================================
  const reducedMotionQuery = window.matchMedia('(prefers-reduced-motion: reduce)');
  let reduceMotion = reducedMotionQuery.matches;
  let width = 0;
  let height = 0;
  let dpr = 1;
  let isVisible = true;
  let rafId = 0;
  let destroyed = false;
  let lastColGap = CONFIG.desktopColGap;
  let lastRowGap = CONFIG.desktopRowGap;
  let lastOffsetX = 0;
  let lastOffsetY = 0;
  let hasClickedOnce = false;

  const pointer = {
    x: -1,
    y: -1,
    nx: 0,
    ny: 0,
    smoothNx: 0,
    smoothNy: 0,
    active: false,
    down: false,
    hoveredHand: 0,
  };

  function hitTestHand(px, py) {
    if (cols === 0 || rows === 0) return 0;
    const c0 = Math.round((px - lastOffsetX) / lastColGap);
    const r0 = Math.round((py - lastOffsetY) / lastRowGap);
    for (let rad = 0; rad <= 3; rad++) {
      for (let dr = -rad; dr <= rad; dr++) {
        const rr = r0 + dr;
        if (rr < 0 || rr >= rows) continue;
        for (let dc = -rad; dc <= rad; dc++) {
          const cc = c0 + dc;
          if (cc < 0 || cc >= cols) continue;
          const hid = handIdBuf[rr * cols + cc];
          if (hid > 0) return hid;
        }
      }
    }
    return 0;
  }

  function igniteHand(handState, clickX, clickY) {
    handState.prevTheme = handState.theme;
    handState.cycleIdx = (handState.cycleIdx + 1) % handState.cycleOrder.length;
    handState.theme = handState.cycleOrder[handState.cycleIdx];
    handState.waveOriginX = clickX;
    handState.waveOriginY = clickY;
    handState.waveAge = 0;
    handState.grabPulse = 1.0;

    const burstTheme = handState.theme === 0 ? handState.prevTheme : handState.theme;
    shockwaves.push({ x: clickX, y: clickY, age: 0, maxAge: 0.72, theme: burstTheme });
    spawnBurstSparks(clickX, clickY, burstTheme, 24);

    if (!hasClickedOnce && hintEl) {
      hasClickedOnce = true;
      hintEl.style.opacity = '0';
    }
  }

  function updatePointerCoords(e) {
    const rect = canvas.getBoundingClientRect();
    pointer.x = e.clientX - rect.left;
    pointer.y = e.clientY - rect.top;
    pointer.nx = clamp((pointer.x / Math.max(1, width)) * 2 - 1, -1, 1);
    pointer.ny = clamp((pointer.y / Math.max(1, height)) * 2 - 1, -1, 1);
    pointer.active = true;
  }

  const onPointerMove = (e) => {
    if (e.pointerType === 'touch') return;
    updatePointerCoords(e);
    const hit = hitTestHand(pointer.x, pointer.y);
    pointer.hoveredHand = hit;
    canvas.style.cursor = pointer.down ? 'grabbing' : hit > 0 ? 'pointer' : 'default';
  };

  const onPointerDown = (e) => {
    updatePointerCoords(e);
    pointer.down = true;
    const hit = hitTestHand(pointer.x, pointer.y);
    pointer.hoveredHand = hit;

    if (hit === 1) {
      igniteHand(leftState, pointer.x, pointer.y);
      canvas.style.cursor = 'grabbing';
    } else if (hit === 2) {
      igniteHand(rightState, pointer.x, pointer.y);
      canvas.style.cursor = 'grabbing';
    } else {
      const nearest = pointer.x < width * 0.5 ? leftState : rightState;
      nearest.grabPulse = 0.65;
      shockwaves.push({ x: pointer.x, y: pointer.y, age: 0, maxAge: 0.52, theme: nearest.theme });
    }

    if (reduceMotion) drawFrame(0, 0.016, false);
  };

  const onPointerUp = () => {
    pointer.down = false;
    canvas.style.cursor = pointer.hoveredHand > 0 ? 'pointer' : 'default';
  };

  const onPointerLeave = () => {
    pointer.active = false;
    pointer.down = false;
    pointer.hoveredHand = 0;
    canvas.style.cursor = 'default';
  };

  window.addEventListener('pointermove', onPointerMove, { passive: true });
  canvas.addEventListener('pointerdown', onPointerDown);
  window.addEventListener('pointerup', onPointerUp);
  document.addEventListener('pointerleave', onPointerLeave);

  function resize() {
    const rect = canvas.getBoundingClientRect();
    width = Math.max(1, Math.floor(rect.width));
    height = Math.max(1, Math.floor(rect.height));
    dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.floor(width * dpr);
    canvas.height = Math.floor(height * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    buildAllAtlases(dpr);
  }

  resize();
  const resizeObserver = new ResizeObserver(() => {
    resize();
    trailBuf.fill(0);
    if (reduceMotion) drawFrame(0, 0.016, false);
  });
  resizeObserver.observe(canvas);

  const intersectionObserver = new IntersectionObserver(
    (entries) => {
      isVisible = entries[0] ? entries[0].isIntersecting : true;
      if (isVisible && !reduceMotion && rafId === 0 && !destroyed) {
        lastNow = performance.now();
        rafId = requestAnimationFrame(tick);
      }
    },
    { threshold: 0.05 }
  );
  intersectionObserver.observe(canvas);

  // =========================================================================
  // Frame renderer
  // =========================================================================
  const startTime = performance.now();
  let lastNow = startTime;
  const prims = [];
  let emberAccum = 0;

  function drawFrame(elapsedSec, dt, useTrails) {
    ctx.clearRect(0, 0, width, height);

    const isMobile = width < 740;
    const colGap = isMobile ? CONFIG.mobileColGap : CONFIG.desktopColGap;
    const rowGap = isMobile ? CONFIG.mobileRowGap : CONFIG.desktopRowGap;

    const nextCols = Math.ceil(width / colGap);
    const nextRows = Math.ceil(height / rowGap);
    if (nextCols !== cols || nextRows !== rows) {
      cols = nextCols;
      rows = nextRows;
      ensureBuffers(cols, rows);
    }

    const offsetX = (width - (cols - 1) * colGap) * 0.5;
    const offsetY = (height - (rows - 1) * rowGap) * 0.5;
    lastColGap = colGap;
    lastRowGap = rowGap;
    lastOffsetX = offsetX;
    lastOffsetY = offsetY;

    const targetNx = CONFIG.cameraParallax && pointer.active ? pointer.nx : 0;
    const targetNy = CONFIG.cameraParallax && pointer.active ? pointer.ny : 0;
    pointer.smoothNx += (targetNx - pointer.smoothNx) * 0.08;
    pointer.smoothNy += (targetNy - pointer.smoothNy) * 0.08;
    const camYaw = pointer.smoothNx * 0.12;
    const camPitch = -pointer.smoothNy * 0.08;

    const dur = CONFIG.loopDurationSec;
    const t = (((elapsedSec % dur) + dur) % dur) / dur;

    const isoScale = isMobile ? Math.max(width * 0.68, 340) : Math.min(width * 0.58, height * 1.15);
    const centerX = width * 0.5;
    const centerY = height * (isMobile ? 0.62 : 0.53);

    const curWorldX = (pointer.x - centerX) / isoScale;
    const curWorldY = -(pointer.y - centerY) / isoScale;

    // 1. Choreography + cursor physics
    const { left, right } = sampleChoreography(t);
    applyCursorBehavior(left, leftState, -1, dt, curWorldX, curWorldY, pointer.active, pointer.down);
    applyCursorBehavior(right, rightState, 1, dt, curWorldX, curWorldY, pointer.active, pointer.down);

    // 2. Geometry + depth + lighting
    prims.length = 0;
    buildHand3D(left, -1, leftState, camYaw, camPitch, centerX, centerY, isoScale, prims);
    buildHand3D(right, 1, rightState, camYaw, camPitch, centerX, centerY, isoScale, prims);
    rasterize3DHands(prims, colGap, rowGap, offsetX, offsetY, centerX, centerY, isoScale, t);

    // 3. Motion trails
    const total = cols * rows;
    if (useTrails) {
      const decay = CONFIG.trailDecay;
      for (let i = 0; i < total; i++) {
        const cur = inkBuf[i];
        const prev = trailBuf[i] * decay;
        if (cur >= prev) {
          trailBuf[i] = cur;
          if (cur > 0.02) {
            trailHandBuf[i] = handIdBuf[i];
            trailGradBuf[i] = gradPosBuf[i];
          }
        } else {
          trailBuf[i] = prev;
          if (prev < 0.015) trailHandBuf[i] = 0;
        }
      }
    } else {
      trailBuf.set(inkBuf);
      trailHandBuf.set(handIdBuf);
      trailGradBuf.set(gradPosBuf);
    }

    // 4. Shockwaves and ambient embers
    for (let i = shockwaves.length - 1; i >= 0; i--) {
      shockwaves[i].age += dt;
      if (shockwaves[i].age >= shockwaves[i].maxAge) shockwaves.splice(i, 1);
    }
    if (!reduceMotion) {
      emberAccum += dt;
      if (emberAccum > 0.065) {
        emberAccum = 0;
        if (leftState.theme > 0) spawnAmbientEmber(leftState);
        if (rightState.theme > 0) spawnAmbientEmber(rightState);
      }
    }

    // Elliptical safe zone that keeps the headline and button clear
    const safeCX = width * 0.5;
    const safeCY = height * 0.38;
    const safeRX = Math.min(width * 0.165, 185);
    const safeRY = Math.min(height * 0.165, 98);

    const srcCell = ATLAS_CELL * atlasDpr;
    const halfCell = ATLAS_CELL * 0.5;
    const waveSpeed = 780;

    // 5. Blit halftone dots from the atlases
    for (let r = 0; r < rows; r++) {
      const py = offsetY + r * rowGap;
      const ny = py / height;
      const vFade = smoothstep(0.04, 0.14, ny) * (1.0 - smoothstep(0.89, 0.99, ny));
      if (vFade <= 0.01) continue;

      const bayerRow = (r & 3) * 4;
      const rowOff = r * cols;
      const sdy = (py - safeCY) / safeRY;
      const sdy2 = sdy * sdy;

      for (let c = 0; c < cols; c++) {
        const idx = rowOff + c;
        const liveInk = inkBuf[idx];
        const trailInk = trailBuf[idx];
        const px = offsetX + c * colGap;

        const val = liveInk > 0.02 ? liveInk : trailInk * 0.54;
        const hid = liveInk > 0.02 ? handIdBuf[idx] : trailHandBuf[idx];
        let waveRingBoost = 0;
        let ringTheme = 0;

        for (let s = 0; s < shockwaves.length; s++) {
          const sw = shockwaves[s];
          const prog = sw.age / sw.maxAge;
          const ringR = prog * 340;
          const dSw = Math.hypot(px - sw.x, py - sw.y);
          const band = Math.abs(dSw - ringR);
          if (band < 26) {
            const boost = (1 - band / 26) * (1 - prog) * 0.72;
            if (boost > waveRingBoost) {
              waveRingBoost = boost;
              ringTheme = sw.theme;
            }
          }
        }

        if (val <= 0.03 && waveRingBoost <= 0.04) continue;

        const sdx = (px - safeCX) / safeRX;
        const safeDist = Math.sqrt(sdx * sdx + sdy2);
        const safeMask = smoothstep(0.72, 1.22, safeDist);
        if (safeMask <= 0.01) continue;

        // Magnetic dot pull and cursor halo
        let cursorBoost = 0;
        let pullDx = 0;
        let pullDy = 0;
        if (pointer.active) {
          const pdx = pointer.x - px;
          const pdy = pointer.y - py;
          const pd2 = pdx * pdx + pdy * pdy;
          if (pd2 < 14400) {
            const pd = Math.sqrt(pd2);
            const falloff = 1.0 - pd / 120;
            cursorBoost = falloff * (pointer.down ? 0.34 : 0.20);
            const pullMag = falloff * falloff * (pointer.down ? 3.8 : 2.1);
            if (pd > 1) {
              pullDx = (pdx / pd) * pullMag;
              pullDy = (pdy / pd) * pullMag;
            }
          }
        }

        const intensity = clamp((val + waveRingBoost + cursorBoost) * vFade * safeMask, 0, 1);
        const threshold = BAYER_4X4[bayerRow + (c & 3)];
        const ditherBias = liveInk > 0.02 ? 0.22 : 0.44;
        const dithered = intensity - threshold * ditherBias;
        if (dithered <= 0.045) continue;

        // Theme, with the radial ignition wave from the click point
        let activeTheme = 0;
        let waveEdgeHighlight = 0;
        if (hid === 1 || hid === 2) {
          const st = hid === 1 ? leftState : rightState;
          if (st.waveAge < 1.35) {
            const distFromClick = Math.hypot(px - st.waveOriginX, py - st.waveOriginY);
            const waveFront = st.waveAge * waveSpeed;
            if (distFromClick <= waveFront) {
              activeTheme = st.theme;
              if (waveFront - distFromClick < 46) {
                waveEdgeHighlight = (1 - (waveFront - distFromClick) / 46) * 0.45;
              }
            } else {
              activeTheme = st.prevTheme;
            }
          } else {
            activeTheme = st.theme;
          }
        } else if (waveRingBoost > 0.04) {
          activeTheme = ringTheme;
        }

        let stopIdx = 0;
        if (activeTheme > 0) {
          const gPos = liveInk > 0.02 ? gradPosBuf[idx] : trailGradBuf[idx];
          const lum = liveInk > 0.02 ? lumBuf[idx] : 0.55;
          const isFire = activeTheme === 2;
          const flow = isFire
            ? Math.sin(py * 0.036 + elapsedSec * 5.2 + px * 0.012) * 0.14 +
              (valueNoise(px * 0.025, py * 0.025 + elapsedSec * 3.4) - 0.5) * 0.22
            : Math.sin(px * 0.024 - elapsedSec * 3.1 + py * 0.018) * 0.16 +
              (valueNoise(px * 0.018 - elapsedSec * 1.4, py * 0.018) - 0.5) * 0.16;
          const gradT = clamp(gPos * 0.52 + lum * 0.46 + flow + waveEdgeHighlight + cursorBoost * 0.45, 0, 1);
          stopIdx = Math.min(GRAD_STOPS - 1, Math.floor(gradT * GRAD_STOPS));
        }

        const level = clamp(dithered * 1.32 + waveEdgeHighlight * 0.35, 0, 1);
        const glyphIdx = Math.min(ATLAS_LEVELS - 1, Math.floor(level * ATLAS_LEVELS));

        ctx.drawImage(
          atlases[activeTheme],
          glyphIdx * srcCell,
          stopIdx * srcCell,
          srcCell,
          srcCell,
          px + pullDx - halfCell,
          py + pullDy - halfCell,
          ATLAS_CELL,
          ATLAS_CELL
        );
      }
    }

    // 6. Ember and cosmic sparks
    for (let i = sparks.length - 1; i >= 0; i--) {
      const sp = sparks[i];
      sp.age += dt;
      if (sp.age >= sp.maxAge) {
        sparks.splice(i, 1);
        continue;
      }
      const prog = sp.age / sp.maxAge;
      sp.x += sp.vx * dt;
      sp.y += sp.vy * dt;
      sp.vx *= 0.96;
      sp.vy += (sp.theme === 2 ? -32 : 12) * dt;

      const alpha = (1 - prog) * 0.85;
      const stopT = clamp(1.0 - prog * 0.65, 0, 1);
      const color = samplePaletteRGB(PALETTES[sp.theme] || PALETTES[1], stopT);
      const rad = sp.size * (1 - prog * 0.55);

      ctx.globalAlpha = alpha;
      ctx.fillStyle = color;
      ctx.beginPath();
      ctx.arc(sp.x, sp.y, rad, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.globalAlpha = 1;
  }

  function tick(now) {
    if (destroyed || !isVisible || document.hidden) {
      rafId = 0;
      return;
    }
    const dt = Math.min(0.05, Math.max(0.001, (now - lastNow) / 1000));
    lastNow = now;
    const elapsedSec = reduceMotion ? 0 : (now - startTime) / 1000;
    drawFrame(elapsedSec, dt, true);
    rafId = reduceMotion ? 0 : requestAnimationFrame(tick);
  }

  const onVisibility = () => {
    if (!document.hidden && isVisible && !reduceMotion && rafId === 0 && !destroyed) {
      lastNow = performance.now();
      rafId = requestAnimationFrame(tick);
    }
  };
  document.addEventListener('visibilitychange', onVisibility);

  const onMotionChange = (e) => {
    reduceMotion = e.matches;
    if (reduceMotion) {
      cancelAnimationFrame(rafId);
      rafId = 0;
      trailBuf.fill(0);
      drawFrame(0, 0.016, false);
    } else if (isVisible && rafId === 0 && !destroyed) {
      lastNow = performance.now();
      rafId = requestAnimationFrame(tick);
    }
  };
  reducedMotionQuery.addEventListener('change', onMotionChange);

  // First frame, then animate
  drawFrame(0, 0.016, false);
  if (!reduceMotion) rafId = requestAnimationFrame(tick);

  return function destroy() {
    destroyed = true;
    cancelAnimationFrame(rafId);
    rafId = 0;
    resizeObserver.disconnect();
    intersectionObserver.disconnect();
    window.removeEventListener('pointermove', onPointerMove);
    canvas.removeEventListener('pointerdown', onPointerDown);
    window.removeEventListener('pointerup', onPointerUp);
    document.removeEventListener('pointerleave', onPointerLeave);
    document.removeEventListener('visibilitychange', onVisibility);
    reducedMotionQuery.removeEventListener('change', onMotionChange);
  };
}
