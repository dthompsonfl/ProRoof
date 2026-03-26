import os

ICONS_DIR = r"C:\Users\leona\AppData\Roaming\SketchUp\SketchUp 2025\SketchUp\Plugins\ProRoof\icons"
os.makedirs(ICONS_DIR, exist_ok=True)

COLORS = {
    "hip": {"primary": "#2E86AB", "secondary": "#1B4965", "accent": "#A9D6E5"},
    "gable": {"primary": "#E07A5F", "secondary": "#BC4749", "accent": "#F4D1AE"},
    "mansard": {"primary": "#7B2D8E", "secondary": "#5A189A", "accent": "#E0AAFF"},
    "shed": {"primary": "#52B788", "secondary": "#2D6A4F", "accent": "#95D5B2"},
    "zone": {"primary": "#F77F00", "secondary": "#D62828", "accent": "#FCBF49"},
    "slope": {"primary": "#6C757D", "secondary": "#495057", "accent": "#ADB5BD"},
    "wizard": {"primary": "#4A90D9", "secondary": "#2E5A8A", "accent": "#A8D4F0"},
    "help": {"primary": "#5B9BD5", "secondary": "#3A6B9A", "accent": "#C8E0F4"},
}


def scale(val, size):
    return round(val * size / 48, 1)


def build_svg(size, *elements):
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 48 48">'
    ]
    parts.append('<rect width="48" height="48" fill="white" rx="4"/>')
    parts.extend(elements)
    parts.append("</svg>")
    return "\n".join(parts)


def write_svg(filename, content):
    path = os.path.join(ICONS_DIR, filename)
    with open(path, "w") as f:
        f.write(content)
    print(f"[ProRoof] Created: {filename}")


def generate_hip(size):
    c = COLORS["hip"]
    s = lambda v: scale(v, size)
    svg = build_svg(
        size,
        f'<polygon points="{s(24)},{s(8)} {s(44)},{s(28)} {s(24)},{s(36)} {s(4)},{s(28)}" fill="{c["primary"]}" stroke="{c["secondary"]}" stroke-width="{s(1.5)}"/>',
        f'<polygon points="{s(4)},{s(28)} {s(24)},{s(36)} {s(24)},{s(44)} {s(4)},{s(36)}" fill="{c["secondary"]}" stroke="{c["secondary"]}" stroke-width="{s(1)}"/>',
        f'<polygon points="{s(44)},{s(28)} {s(24)},{s(36)} {s(24)},{s(44)} {s(44)},{s(36)}" fill="{c["accent"]}" stroke="{c["secondary"]}" stroke-width="{s(1)}"/>',
        f'<line x1="{s(24)}" y1="{s(8)}" x2="{s(24)}" y2="{s(44)}" stroke="{c["secondary"]}" stroke-width="{s(1.5)}"/>',
        f'<rect x="{s(2)}" y="{s(44)}" width="{s(44)}" height="{s(2)}" fill="{c["secondary"]}"/>',
    )
    write_svg(f"hip_{size}.svg", svg)


def generate_gable(size):
    c = COLORS["gable"]
    s = lambda v: scale(v, size)
    svg = build_svg(
        size,
        f'<polygon points="{s(4)},{s(20)} {s(44)},{s(20)} {s(24)},{s(6)}" fill="{c["primary"]}" stroke="{c["secondary"]}" stroke-width="{s(1.5)}"/>',
        f'<rect x="{s(4)}" y="{s(20)}" width="{s(40)}" height="{s(24)}" fill="{c["accent"]}" stroke="{c["secondary"]}" stroke-width="{s(1)}"/>',
        f'<line x1="{s(24)}" y1="{s(6)}" x2="{s(24)}" y2="{s(44)}" stroke="{c["secondary"]}" stroke-width="{s(1.5)}"/>',
        f'<line x1="{s(4)}" y1="{s(20)}" x2="{s(44)}" y2="{s(20)}" stroke="{c["secondary"]}" stroke-width="{s(1.5)}"/>',
    )
    write_svg(f"gable_{size}.svg", svg)


def generate_mansard(size):
    c = COLORS["mansard"]
    s = lambda v: scale(v, size)
    svg = build_svg(
        size,
        f'<rect x="{s(4)}" y="{s(12)}" width="{s(40)}" height="{s(8)}" fill="{c["primary"]}" stroke="{c["secondary"]}" stroke-width="{s(1.5)}"/>',
        f'<polygon points="{s(4)},{s(20)} {s(44)},{s(20)} {s(24)},{s(6)}" fill="{c["secondary"]}" stroke="{c["secondary"]}" stroke-width="{s(1)}"/>',
        f'<rect x="{s(4)}" y="{s(20)}" width="{s(40)}" height="{s(24)}" fill="{c["accent"]}" stroke="{c["secondary"]}" stroke-width="{s(1)}"/>',
        f'<line x1="{s(4)}" y1="{s(20)}" x2="{s(44)}" y2="{s(20)}" stroke="{c["secondary"]}" stroke-width="{s(2)}"/>',
    )
    write_svg(f"mansard_{size}.svg", svg)


def generate_shed(size):
    c = COLORS["shed"]
    s = lambda v: scale(v, size)
    svg = build_svg(
        size,
        f'<polygon points="{s(4)},{s(12)} {s(44)},{s(24)} {s(44)},{s(44)} {s(4)},{s(44)}" fill="{c["primary"]}" stroke="{c["secondary"]}" stroke-width="{s(1.5)}"/>',
        f'<line x1="{s(8)}" y1="{s(42)}" x2="{s(40)}" y2="{s(28)}" stroke="{c["accent"]}" stroke-width="{s(2)}" stroke-dasharray="{s(3)},{s(2)}"/>',
        f'<polygon points="{s(38)},{s(26)} {s(42)},{s(30)} {s(36)},{s(30)}" fill="{c["accent"]}"/>',
    )
    write_svg(f"shed_{size}.svg", svg)


def generate_zone(size):
    c = COLORS["zone"]
    s = lambda v: scale(v, size)
    svg = build_svg(
        size,
        f'<rect x="{s(4)}" y="{s(4)}" width="{s(19)}" height="{s(19)}" fill="{c["primary"]}" stroke="{c["secondary"]}" stroke-width="{s(1)}"/>',
        f'<rect x="{s(25)}" y="{s(4)}" width="{s(19)}" height="{s(19)}" fill="{c["secondary"]}" stroke="{c["secondary"]}" stroke-width="{s(1)}"/>',
        f'<rect x="{s(4)}" y="{s(25)}" width="{s(19)}" height="{s(19)}" fill="{c["accent"]}" stroke="{c["secondary"]}" stroke-width="{s(1)}"/>',
        f'<rect x="{s(25)}" y="{s(25)}" width="{s(19)}" height="{s(19)}" fill="{c["primary"]}" stroke="{c["secondary"]}" stroke-width="{s(1)}"/>',
        f'<line x1="{s(24)}" y1="{s(4)}" x2="{s(24)}" y2="{s(44)}" stroke="#333" stroke-width="{s(1.5)}"/>',
        f'<line x1="{s(4)}" y1="{s(24)}" x2="{s(44)}" y2="{s(24)}" stroke="#333" stroke-width="{s(1.5)}"/>',
    )
    write_svg(f"zone_{size}.svg", svg)


def generate_slope(size):
    c = COLORS["slope"]
    s = lambda v: scale(v, size)
    svg = build_svg(
        size,
        f'<path d="M {s(12)},{s(36)} Q {s(12)},{s(20)} {s(24)},{s(20)} Q {s(36)},{s(20)} {s(36)},{s(36)}" fill="none" stroke="{c["primary"]}" stroke-width="{s(2.5)}"/>',
        f'<line x1="{s(24)}" y1="{s(36)}" x2="{s(12)}" y2="{s(36)}" stroke="{c["secondary"]}" stroke-width="{s(2)}"/>',
        f'<line x1="{s(24)}" y1="{s(36)}" x2="{s(36)}" y2="{s(20)}" stroke="{c["secondary"]}" stroke-width="{s(2)}"/>',
        f'<circle cx="{s(24)}" cy="{s(36)}" r="{s(3)}" fill="{c["primary"]}"/>',
        f'<text x="{s(16)}" y="{s(30)}" font-size="{s(8)}" fill="{c["accent"]}" font-family="Arial">30</text>',
    )
    write_svg(f"slope_{size}.svg", svg)


def generate_wizard(size):
    c = COLORS["wizard"]
    s = lambda v: scale(v, size)
    svg = build_svg(
        size,
        f'<rect x="{s(8)}" y="{s(6)}" width="{s(32)}" height="{s(36)}" rx="{s(3)}" fill="{c["primary"]}" stroke="{c["secondary"]}" stroke-width="{s(1.5)}"/>',
        f'<line x1="{s(12)}" y1="{s(14)}" x2="{s(36)}" y2="{s(14)}" stroke="white" stroke-width="{s(2)}"/>',
        f'<line x1="{s(12)}" y1="{s(22)}" x2="{s(30)}" y2="{s(22)}" stroke="white" stroke-width="{s(2)}"/>',
        f'<line x1="{s(12)}" y1="{s(30)}" x2="{s(32)}" y2="{s(30)}" stroke="white" stroke-width="{s(2)}"/>',
        f'<circle cx="{s(36)}" cy="{s(36)}" r="{s(8)}" fill="{c["accent"]}"/>',
        f'<text x="{s(33)}" y="{s(39)}" font-size="{s(10)}" fill="{c["secondary"]}" font-weight="bold" font-family="Arial">W</text>',
    )
    write_svg(f"wizard_{size}.svg", svg)


def generate_help(size):
    c = COLORS["help"]
    s = lambda v: scale(v, size)
    svg = build_svg(
        size,
        f'<circle cx="{s(24)}" cy="{s(24)}" r="{s(20)}" fill="{c["primary"]}" stroke="{c["secondary"]}" stroke-width="{s(1.5)}"/>',
        f'<text x="{s(17)}" y="{s(32)}" font-size="{s(24)}" fill="white" font-weight="bold" font-family="Arial">?</text>',
    )
    write_svg(f"help_{size}.svg", svg)


def generate_all():
    for size in [24, 32, 48]:
        generate_hip(size)
        generate_gable(size)
        generate_mansard(size)
        generate_shed(size)
        generate_zone(size)
        generate_slope(size)
        generate_wizard(size)
        generate_help(size)
    print("[ProRoof] Generated all toolbar icons")


if __name__ == "__main__":
    generate_all()
