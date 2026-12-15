#!/usr/bin/env python3
"""
Deterministic brand asset generator for VEDA (Unified EDA Workbench & Integrator).

Generates:
  - assets/logo/veda-icon.svg      (512x512 vector icon)
  - assets/logo/veda-banner.svg    (1200x300 GitHub README hero banner)
  - assets/logo/veda-icon-512.png  (4x-supersampled 512x512 desktop PNG)
  - assets/logo/veda-icon-128.png  (128x128 crisp PNG)
  - assets/logo/veda-icon.ico      (multi-resolution ICO: 16..256px)

Usage:
  python3 scripts/generate-brand-assets.py
  python3 scripts/generate-brand-assets.py --check
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

REPO_ROOT = Path(__file__).resolve().parent.parent
LOGO_DIR = REPO_ROOT / "assets" / "logo"

ICON_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512" role="img" aria-labelledby="vedaIconTitle vedaIconDesc">
  <title id="vedaIconTitle">VEDA — Unified EDA Workbench &amp; Toolchain Integrator</title>
  <desc id="vedaIconDesc">Dark silicon IC package squircle with four-tier process-isolated bus pins surrounding a luminous cyan-and-emerald V waveguide, amber micro-kernel diamond node, and digital waveform pulse.</desc>
  <defs>
    <linearGradient id="dieBg" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#0A1020"/>
      <stop offset="52%" stop-color="#101B33"/>
      <stop offset="100%" stop-color="#091326"/>
    </linearGradient>
    <radialGradient id="coreHalo" cx="50%" cy="54%" r="44%">
      <stop offset="0%" stop-color="#38BDF8" stop-opacity="0.22"/>
      <stop offset="55%" stop-color="#10B981" stop-opacity="0.10"/>
      <stop offset="100%" stop-color="#0B1221" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="dieBorder" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#38BDF8" stop-opacity="0.72"/>
      <stop offset="50%" stop-color="#1E3A5F" stop-opacity="0.90"/>
      <stop offset="100%" stop-color="#34D399" stop-opacity="0.72"/>
    </linearGradient>
    <linearGradient id="leftWing" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#7DD3FC"/>
      <stop offset="55%" stop-color="#38BDF8"/>
      <stop offset="100%" stop-color="#0284C7"/>
    </linearGradient>
    <linearGradient id="rightWing" x1="100%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#6EE7B7"/>
      <stop offset="55%" stop-color="#34D399"/>
      <stop offset="100%" stop-color="#059669"/>
    </linearGradient>
    <linearGradient id="kernelNode" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#FDE68A"/>
      <stop offset="50%" stop-color="#FBBF24"/>
      <stop offset="100%" stop-color="#D97706"/>
    </linearGradient>
    <linearGradient id="pulseStroke" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#38BDF8"/>
      <stop offset="50%" stop-color="#FDE68A"/>
      <stop offset="100%" stop-color="#34D399"/>
    </linearGradient>
    <filter id="softGlow" x="-20%" y="-20%" width="140%" height="140%">
      <feGaussianBlur stdDeviation="5" result="blur"/>
      <feMerge>
        <feMergeNode in="blur"/>
        <feMergeNode in="SourceGraphic"/>
      </feMerge>
    </filter>
    <pattern id="dieGrid" width="32" height="32" patternUnits="userSpaceOnUse">
      <path d="M 32 0 L 0 0 0 32" fill="none" stroke="#1E3A5F" stroke-width="0.9" stroke-opacity="0.28"/>
    </pattern>
  </defs>

  <!-- Outer Silicon IC Package -->
  <rect x="20" y="20" width="472" height="472" rx="96" fill="url(#dieBg)" stroke="url(#dieBorder)" stroke-width="5"/>
  <rect x="34" y="34" width="444" height="444" rx="84" fill="url(#dieGrid)"/>
  <rect x="34" y="34" width="444" height="444" rx="84" fill="url(#coreHalo)"/>

  <!-- Precision Corner Fiducials -->
  <g stroke="#334155" stroke-width="2.5" fill="none" stroke-linecap="round">
    <path d="M 74 96 L 74 74 L 96 74"/>
    <path d="M 416 74 L 438 74 L 438 96"/>
    <path d="M 74 416 L 74 438 L 96 438"/>
    <path d="M 416 438 L 438 438 L 438 416"/>
  </g>

  <!-- Four-Tier Process-Isolated Bus Contact Pins -->
  <!-- Top: Tier A Permissive Pack (Cyan) -->
  <g fill="#38BDF8" opacity="0.92">
    <rect x="176" y="42" width="16" height="30" rx="5"/>
    <rect x="218" y="42" width="16" height="30" rx="5"/>
    <rect x="278" y="42" width="16" height="30" rx="5"/>
    <rect x="320" y="42" width="16" height="30" rx="5"/>
  </g>
  <!-- Right: Tier B Weak-Copyleft Process Engines (Emerald) -->
  <g fill="#34D399" opacity="0.92">
    <rect x="440" y="176" width="30" height="16" rx="5"/>
    <rect x="440" y="218" width="30" height="16" rx="5"/>
    <rect x="440" y="278" width="30" height="16" rx="5"/>
    <rect x="440" y="320" width="30" height="16" rx="5"/>
  </g>
  <!-- Bottom: Tier C GPL BYOT Opt-In Isolation (Amber) -->
  <g fill="#FBBF24" opacity="0.90">
    <rect x="176" y="440" width="16" height="30" rx="5"/>
    <rect x="218" y="440" width="16" height="30" rx="5"/>
    <rect x="278" y="440" width="16" height="30" rx="5"/>
    <rect x="320" y="440" width="16" height="30" rx="5"/>
  </g>
  <!-- Left: Tier D Commercial EDA HostCleanEnv (Violet) -->
  <g fill="#A78BFA" opacity="0.90">
    <rect x="42" y="176" width="30" height="16" rx="5"/>
    <rect x="42" y="218" width="30" height="16" rx="5"/>
    <rect x="42" y="278" width="30" height="16" rx="5"/>
    <rect x="42" y="320" width="30" height="16" rx="5"/>
  </g>

  <!-- Neutral IPC Process-Boundary Isolation Ring (Octagon + Dashed Bus) -->
  <polygon points="154,98 358,98 414,154 414,358 358,414 154,414 98,358 98,154"
           fill="#0D172B" fill-opacity="0.82" stroke="#25426B" stroke-width="3.5"/>
  <circle cx="256" cy="256" r="142" fill="none" stroke="#38BDF8" stroke-opacity="0.24" stroke-width="2" stroke-dasharray="10 8"/>

  <!-- Luminous Dual-Wing V Waveguide (Left = VPlatform Cyan, Right = CI-VeriCore Emerald) -->
  <g filter="url(#softGlow)">
    <!-- Left Arm (VPlatform) -->
    <polygon points="134,148 186,148 256,318 230,360" fill="url(#leftWing)"/>
    <!-- Right Arm (CI-VeriCore) -->
    <polygon points="378,148 326,148 256,318 282,360" fill="url(#rightWing)"/>
  </g>

  <!-- Inner Chamfer Highlights on V Arms -->
  <line x1="158" y1="158" x2="236" y2="338" stroke="#E0F2FE" stroke-opacity="0.55" stroke-width="3" stroke-linecap="round"/>
  <line x1="354" y1="158" x2="276" y2="338" stroke="#D1FAE5" stroke-opacity="0.55" stroke-width="3" stroke-linecap="round"/>

  <!-- Digital Clock / Waveform Step Pulse Across Core -->
  <path d="M 116 244 L 166 244 L 166 212 L 214 212 L 214 274 L 298 274 L 298 212 L 346 212 L 346 244 L 396 244"
        fill="none" stroke="url(#pulseStroke)" stroke-width="6.5" stroke-linecap="round" stroke-linejoin="round" filter="url(#softGlow)"/>

  <!-- Micro-Kernel Junction Diamond Node (Apex Hub) -->
  <g filter="url(#softGlow)">
    <polygon points="256,304 288,336 256,368 224,336" fill="url(#kernelNode)" stroke="#FEF3C7" stroke-width="3"/>
    <circle cx="256" cy="336" r="9" fill="#0B1221"/>
  </g>

  <!-- Terminal Signal Nodes -->
  <circle cx="116" cy="244" r="6.5" fill="#38BDF8" stroke="#0B1221" stroke-width="2.5"/>
  <circle cx="396" cy="244" r="6.5" fill="#34D399" stroke="#0B1221" stroke-width="2.5"/>
</svg>
"""

BANNER_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 300" width="1200" height="300" role="img" aria-labelledby="vedaBannerTitle vedaBannerDesc">
  <title id="vedaBannerTitle">VEDA — Unified EDA Workbench &amp; Process-Isolated Toolchain Integrator</title>
  <desc id="vedaBannerDesc">Hero banner for VEDA featuring the silicon V icon on the left, VEDA wordmark, bilingual subtitle, and integrated architecture badges.</desc>
  <defs>
    <linearGradient id="bannerBg" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#070D19"/>
      <stop offset="55%" stop-color="#0F1B33"/>
      <stop offset="100%" stop-color="#081426"/>
    </linearGradient>
    <radialGradient id="bannerGlowL" cx="16%" cy="50%" r="34%">
      <stop offset="0%" stop-color="#38BDF8" stop-opacity="0.24"/>
      <stop offset="100%" stop-color="#070D19" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="bannerGlowR" cx="86%" cy="46%" r="38%">
      <stop offset="0%" stop-color="#34D399" stop-opacity="0.16"/>
      <stop offset="100%" stop-color="#070D19" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="bannerBorder" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#38BDF8" stop-opacity="0.7"/>
      <stop offset="50%" stop-color="#1E3A5F" stop-opacity="0.9"/>
      <stop offset="100%" stop-color="#34D399" stop-opacity="0.7"/>
    </linearGradient>
    <linearGradient id="wordmarkGrad" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#E0F2FE"/>
      <stop offset="48%" stop-color="#7DD3FC"/>
      <stop offset="100%" stop-color="#6EE7B7"/>
    </linearGradient>
    <linearGradient id="bLeftWing" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#7DD3FC"/>
      <stop offset="100%" stop-color="#0284C7"/>
    </linearGradient>
    <linearGradient id="bRightWing" x1="100%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#6EE7B7"/>
      <stop offset="100%" stop-color="#059669"/>
    </linearGradient>
    <linearGradient id="bKernelNode" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#FDE68A"/>
      <stop offset="100%" stop-color="#D97706"/>
    </linearGradient>
    <pattern id="bannerGrid" width="30" height="30" patternUnits="userSpaceOnUse">
      <path d="M 30 0 L 0 0 0 30" fill="none" stroke="#1E3A5F" stroke-width="0.8" stroke-opacity="0.28"/>
    </pattern>
  </defs>

  <rect x="4" y="4" width="1192" height="292" rx="26" fill="url(#bannerBg)" stroke="url(#bannerBorder)" stroke-width="2.5"/>
  <rect x="10" y="10" width="1180" height="280" rx="22" fill="url(#bannerGrid)"/>
  <rect x="10" y="10" width="1180" height="280" rx="22" fill="url(#bannerGlowL)"/>
  <rect x="10" y="10" width="1180" height="280" rx="22" fill="url(#bannerGlowR)"/>

  <!-- Background Decorative Waveform Trace on Right -->
  <path d="M 880 68 L 930 68 L 930 44 L 986 44 L 986 92 L 1044 92 L 1044 44 L 1106 44 L 1106 68 L 1160 68"
        fill="none" stroke="#34D399" stroke-opacity="0.22" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M 910 236 L 960 236 L 960 212 L 1018 212 L 1018 258 L 1084 258 L 1084 236 L 1160 236"
        fill="none" stroke="#38BDF8" stroke-opacity="0.22" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>

  <!-- Embedded Scaled VEDA Icon (216x216 centered at left) -->
  <g transform="translate(56, 42) scale(0.421875)">
    <rect x="20" y="20" width="472" height="472" rx="96" fill="#0B1325" stroke="url(#bannerBorder)" stroke-width="8"/>
    <g fill="#38BDF8"><rect x="176" y="42" width="16" height="30" rx="5"/><rect x="218" y="42" width="16" height="30" rx="5"/><rect x="278" y="42" width="16" height="30" rx="5"/><rect x="320" y="42" width="16" height="30" rx="5"/></g>
    <g fill="#34D399"><rect x="440" y="176" width="30" height="16" rx="5"/><rect x="440" y="218" width="30" height="16" rx="5"/><rect x="440" y="278" width="30" height="16" rx="5"/><rect x="440" y="320" width="30" height="16" rx="5"/></g>
    <g fill="#FBBF24"><rect x="176" y="440" width="16" height="30" rx="5"/><rect x="218" y="440" width="16" height="30" rx="5"/><rect x="278" y="440" width="16" height="30" rx="5"/><rect x="320" y="440" width="16" height="30" rx="5"/></g>
    <g fill="#A78BFA"><rect x="42" y="176" width="30" height="16" rx="5"/><rect x="42" y="218" width="30" height="16" rx="5"/><rect x="42" y="278" width="30" height="16" rx="5"/><rect x="42" y="320" width="30" height="16" rx="5"/></g>
    <polygon points="154,98 358,98 414,154 414,358 358,414 154,414 98,358 98,154" fill="#0D172B" stroke="#25426B" stroke-width="6"/>
    <polygon points="134,148 186,148 256,318 230,360" fill="url(#bLeftWing)"/>
    <polygon points="378,148 326,148 256,318 282,360" fill="url(#bRightWing)"/>
    <path d="M 116 244 L 166 244 L 166 212 L 214 212 L 214 274 L 298 274 L 298 212 L 346 212 L 346 244 L 396 244"
          fill="none" stroke="#FDE68A" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>
    <polygon points="256,304 288,336 256,368 224,336" fill="url(#bKernelNode)" stroke="#FEF3C7" stroke-width="4"/>
    <circle cx="256" cy="336" r="10" fill="#0B1221"/>
  </g>

  <!-- Wordmark & Taglines -->
  <text x="312" y="114" font-family="Inter, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif"
        font-size="74" font-weight="800" letter-spacing="8" fill="url(#wordmarkGrad)">VEDA</text>
  <rect x="614" y="70" width="136" height="32" rx="16" fill="#0EA5E9" fill-opacity="0.16" stroke="#38BDF8" stroke-opacity="0.55" stroke-width="1.5"/>
  <text x="682" y="91" text-anchor="middle" font-family="ui-monospace, SFMono-Regular, Menlo, monospace"
        font-size="14" font-weight="700" fill="#7DD3FC">INTEGRATOR</text>

  <text x="314" y="156" font-family="Inter, 'Segoe UI', Roboto, Arial, sans-serif"
        font-size="21" font-weight="600" fill="#E2E8F0">Unified EDA Workbench &amp; Process-Isolated Toolchain Integrator</text>
  <text x="314" y="188" font-family="'Noto Sans CJK SC', 'PingFang SC', 'Microsoft YaHei', sans-serif"
        font-size="18" font-weight="500" fill="#94A3B8">微内核 EDA 统一工作台与多工具协议隔离集成发行版 · VPlatform + CI-VeriCore</text>

  <!-- Architecture Feature Pills -->
  <g font-family="ui-monospace, SFMono-Regular, Menlo, monospace" font-size="13" font-weight="600">
    <rect x="314" y="216" width="152" height="32" rx="8" fill="#0E223D" stroke="#38BDF8" stroke-opacity="0.55"/>
    <text x="390" y="237" text-anchor="middle" fill="#7DD3FC">VPlatform dev</text>

    <rect x="478" y="216" width="166" height="32" rx="8" fill="#0C2A25" stroke="#34D399" stroke-opacity="0.55"/>
    <text x="561" y="237" text-anchor="middle" fill="#6EE7B7">CI-VeriCore dev</text>

    <rect x="656" y="216" width="144" height="32" rx="8" fill="#2A200E" stroke="#FBBF24" stroke-opacity="0.55"/>
    <text x="728" y="237" text-anchor="middle" fill="#FDE68A">4-Tier License</text>

    <rect x="812" y="216" width="136" height="32" rx="8" fill="#1F1A38" stroke="#A78BFA" stroke-opacity="0.55"/>
    <text x="880" y="237" text-anchor="middle" fill="#DDD6FE">Zero-Port IPC</text>

    <rect x="960" y="216" width="166" height="32" rx="8" fill="#132238" stroke="#64748B" stroke-opacity="0.65"/>
    <text x="1043" y="237" text-anchor="middle" fill="#E2E8F0">16+ Tool Mounts</text>
  </g>
</svg>
"""


def lerp_color(c1: tuple[int, int, int], c2: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(round(c1[0] + (c2[0] - c1[0]) * t)),
        int(round(c1[1] + (c2[1] - c1[1]) * t)),
        int(round(c1[2] + (c2[2] - c1[2]) * t)),
    )


def render_icon_png(size: int = 512) -> Image.Image:
    """Renders a 4x-supersampled anti-aliased raster version matching veda-icon.svg."""
    scale = 4
    dim = 512 * scale
    s = lambda v: int(round(v * scale))

    # Base transparent canvas
    canvas = Image.new("RGBA", (dim, dim), (0, 0, 0, 0))

    # Diagonal silicon die gradient
    grad = Image.new("RGBA", (dim, dim), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(grad)
    top_col = (10, 16, 32)
    mid_col = (16, 27, 51)
    bot_col = (9, 19, 38)
    for y in range(dim):
        t = y / (dim - 1)
        col = lerp_color(top_col, mid_col, t * 2) if t < 0.5 else lerp_color(mid_col, bot_col, (t - 0.5) * 2)
        gdraw.line([(0, y), (dim, y)], fill=(*col, 255))

    # Rounded squircle mask
    mask = Image.new("L", (dim, dim), 0)
    mdraw = ImageDraw.Draw(mask)
    mdraw.rounded_rectangle([s(20), s(20), s(492), s(492)], radius=s(96), fill=255)
    canvas.paste(grad, (0, 0), mask)

    # Subtle circuit grid clipped to inner squircle
    grid_layer = Image.new("RGBA", (dim, dim), (0, 0, 0, 0))
    grid_draw = ImageDraw.Draw(grid_layer)
    for coord in range(s(32), dim, s(32)):
        grid_draw.line([(coord, s(34)), (coord, s(478))], fill=(30, 58, 95, 68), width=scale)
        grid_draw.line([(s(34), coord), (s(478), coord)], fill=(30, 58, 95, 68), width=scale)
    inner_mask = Image.new("L", (dim, dim), 0)
    ImageDraw.Draw(inner_mask).rounded_rectangle([s(34), s(34), s(478), s(478)], radius=s(84), fill=255)
    canvas = Image.alpha_composite(canvas, Image.composite(grid_layer, Image.new("RGBA", (dim, dim), (0, 0, 0, 0)), inner_mask))

    # Soft central cyan/emerald halo
    halo = Image.new("RGBA", (dim, dim), (0, 0, 0, 0))
    hdraw = ImageDraw.Draw(halo)
    hdraw.ellipse([s(96), s(112), s(416), s(432)], fill=(56, 189, 248, 48))
    hdraw.ellipse([s(156), s(160), s(356), s(360)], fill=(52, 211, 153, 38))
    halo = halo.filter(ImageFilter.GaussianBlur(radius=s(36)))
    canvas = Image.alpha_composite(canvas, Image.composite(halo, Image.new("RGBA", (dim, dim), (0, 0, 0, 0)), inner_mask))

    draw = ImageDraw.Draw(canvas)

    # Outer squircle border
    draw.rounded_rectangle(
        [s(20), s(20), s(492), s(492)],
        radius=s(96),
        outline=(48, 128, 182, 220),
        width=s(5),
    )

    # Corner fiducials
    fid_col = (51, 65, 85, 255)
    fid_w = s(2.5)
    for pts in [
        [(s(74), s(96)), (s(74), s(74)), (s(96), s(74))],
        [(s(416), s(74)), (s(438), s(74)), (s(438), s(96))],
        [(s(74), s(416)), (s(74), s(438)), (s(96), s(438))],
        [(s(416), s(438)), (s(438), s(438)), (s(438), s(416))],
    ]:
        draw.line(pts, fill=fid_col, width=fid_w, joint="curve")

    # 4-tier bus pins
    for x in (176, 218, 278, 320):
        draw.rounded_rectangle([s(x), s(42), s(x + 16), s(72)], radius=s(5), fill=(56, 189, 248, 238))
        draw.rounded_rectangle([s(x), s(440), s(x + 16), s(470)], radius=s(5), fill=(251, 191, 36, 235))
    for y in (176, 218, 278, 320):
        draw.rounded_rectangle([s(440), s(y), s(470), s(y + 16)], radius=s(5), fill=(52, 211, 153, 238))
        draw.rounded_rectangle([s(42), s(y), s(72), s(y + 16)], radius=s(5), fill=(167, 139, 250, 235))

    # Neutral isolation octagon
    oct_pts = [
        (s(154), s(98)), (s(358), s(98)), (s(414), s(154)), (s(414), s(358)),
        (s(358), s(414)), (s(154), s(414)), (s(98), s(358)), (s(98), s(154)),
    ]
    draw.polygon(oct_pts, fill=(13, 23, 43, 218), outline=(37, 66, 107, 255))
    draw.line(oct_pts + [oct_pts[0]], fill=(37, 66, 107, 255), width=s(3.5))

    # Dashed circular bus ring
    for deg in range(0, 360, 12):
        a0 = math.radians(deg)
        a1 = math.radians(deg + 6.5)
        r = s(142)
        cx, cy = s(256), s(256)
        p0 = (cx + r * math.cos(a0), cy + r * math.sin(a0))
        p1 = (cx + r * math.cos(a1), cy + r * math.sin(a1))
        draw.line([p0, p1], fill=(56, 189, 248, 72), width=s(2))

    # Glow layer for V wings, pulse, and apex diamond
    glow_layer = Image.new("RGBA", (dim, dim), (0, 0, 0, 0))
    gl_draw = ImageDraw.Draw(glow_layer)
    left_pts = [(s(134), s(148)), (s(186), s(148)), (s(256), s(318)), (s(230), s(360))]
    right_pts = [(s(378), s(148)), (s(326), s(148)), (s(256), s(318)), (s(282), s(360))]
    pulse_pts = [
        (s(116), s(244)), (s(166), s(244)), (s(166), s(212)), (s(214), s(212)),
        (s(214), s(274)), (s(298), s(274)), (s(298), s(212)), (s(346), s(212)),
        (s(346), s(244)), (s(396), s(244)),
    ]
    diamond_pts = [(s(256), s(304)), (s(288), s(336)), (s(256), s(368)), (s(224), s(336))]

    gl_draw.polygon(left_pts, fill=(56, 189, 248, 130))
    gl_draw.polygon(right_pts, fill=(52, 211, 153, 130))
    gl_draw.line(pulse_pts, fill=(253, 230, 138, 160), width=s(10))
    gl_draw.polygon(diamond_pts, fill=(251, 191, 36, 165))
    glow_layer = glow_layer.filter(ImageFilter.GaussianBlur(radius=s(8)))
    canvas = Image.alpha_composite(canvas, glow_layer)
    draw = ImageDraw.Draw(canvas)

    # Crisp foreground V arms
    draw.polygon(left_pts, fill=(56, 189, 248, 255))
    draw.polygon(right_pts, fill=(52, 211, 153, 255))
    draw.line([(s(158), s(158)), (s(236), s(338))], fill=(224, 242, 254, 155), width=s(3))
    draw.line([(s(354), s(158)), (s(276), s(338))], fill=(209, 250, 229, 155), width=s(3))

    # Crisp waveform step pulse
    draw.line(pulse_pts, fill=(253, 230, 138, 255), width=s(6.5), joint="curve")
    for px, py in pulse_pts:
        r = s(3.25)
        draw.ellipse([px - r, py - r, px + r, py + r], fill=(253, 230, 138, 255))

    # Micro-kernel diamond node
    draw.polygon(diamond_pts, fill=(251, 191, 36, 255))
    draw.line(diamond_pts + [diamond_pts[0]], fill=(254, 243, 199, 255), width=s(3))
    r_inner = s(9)
    draw.ellipse([s(256) - r_inner, s(336) - r_inner, s(256) + r_inner, s(336) + r_inner], fill=(11, 18, 33, 255))

    # Terminal signal dots
    for cx, col in [(116, (56, 189, 248, 255)), (396, (52, 211, 153, 255))]:
        r_out = s(8)
        r_in = s(5.5)
        draw.ellipse([s(cx) - r_out, s(244) - r_out, s(cx) + r_out, s(244) + r_out], fill=(11, 18, 33, 255))
        draw.ellipse([s(cx) - r_in, s(244) - r_in, s(cx) + r_in, s(244) + r_in], fill=col)

    return canvas.resize((size, size), Image.Resampling.LANCZOS)


def generate_assets() -> None:
    LOGO_DIR.mkdir(parents=True, exist_ok=True)
    (LOGO_DIR / "veda-icon.svg").write_text(ICON_SVG.strip() + "\n", encoding="utf-8")
    (LOGO_DIR / "veda-banner.svg").write_text(BANNER_SVG.strip() + "\n", encoding="utf-8")

    img_512 = render_icon_png(512)
    img_512.save(LOGO_DIR / "veda-icon-512.png", format="PNG", optimize=True)

    img_128 = img_512.resize((128, 128), Image.Resampling.LANCZOS)
    img_128.save(LOGO_DIR / "veda-icon-128.png", format="PNG", optimize=True)

    img_512.save(
        LOGO_DIR / "veda-icon.ico",
        format="ICO",
        sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    print(f"Generated brand assets in {LOGO_DIR}")


def check_assets() -> int:
    expected = [
        ("veda-icon.svg", None),
        ("veda-banner.svg", None),
        ("veda-icon-512.png", (512, 512)),
        ("veda-icon-128.png", (128, 128)),
        ("veda-icon.ico", None),
    ]
    errors: list[str] = []
    for name, dims in expected:
        p = LOGO_DIR / name
        if not p.is_file() or p.stat().st_size == 0:
            errors.append(f"missing or empty asset: {p}")
            continue
        if name.endswith(".svg"):
            text = p.read_text(encoding="utf-8")
            if "<svg" not in text or "</svg>" not in text:
                errors.append(f"invalid SVG markup: {p}")
        elif dims is not None:
            with Image.open(p) as im:
                if im.size != dims:
                    errors.append(f"{p} size {im.size} != expected {dims}")
        elif name.endswith(".ico"):
            with Image.open(p) as im:
                if im.format != "ICO":
                    errors.append(f"{p} format {im.format} != ICO")
    if errors:
        for err in errors:
            print(f"error: {err}", file=sys.stderr)
        return 1
    print(f"brand assets OK ({len(expected)} files verified in {LOGO_DIR})")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate or verify VEDA SVG/PNG/ICO brand assets.")
    parser.add_argument("--check", action="store_true", help="Verify generated assets exist and are valid.")
    args = parser.parse_args()
    if args.check:
        return check_assets()
    generate_assets()
    return check_assets()


if __name__ == "__main__":
    raise SystemExit(main())
