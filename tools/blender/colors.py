def channels(color: str) -> list:
    return [int(color[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]


def linear(color: str) -> tuple:
    """sRGB hex to the linear RGBA that Blender materials expect."""
    return (*(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels(color)), 1.0)


def shade(color: str, factor: float) -> str:
    return "".join("%02X" % min(255, max(0, round(c * 255.0 * factor))) for c in channels(color))
