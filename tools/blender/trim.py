import numpy as np

STEP = 2
MIN_SIDE = 4


def box(alphas: list) -> tuple:
    """Shared crop that keeps the horizontal centre and the bottom edge, so pivots stay valid."""
    covered = np.logical_or.reduce([alpha > 0 for alpha in alphas])
    height, width = covered.shape
    rows, columns = np.where(covered)
    center = width // 2
    half = max(center - columns.min(), columns.max() + 1 - center, MIN_SIDE)
    half = min(int(half + half % STEP), center)
    top = int(rows.min() - rows.min() % STEP)
    return top, height, center - half, center + half


def crop(frame: np.ndarray, area: tuple) -> np.ndarray:
    top, bottom, left, right = area
    return frame[top:bottom, left:right]
