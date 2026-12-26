"""Home page components shared by the English and Simplified Chinese sites."""

# Outlined icons share the text color. Decorative paths always have text labels.
PATHS = {
    "arrow": "M4 12h16m-6-6 6 6-6 6",
    "book": "M12 6Q7 3 2 5v14q5-2 10 1 5-3 10-1V5q-5-2-10 1v14",
    "table": "M5 4h14q2 0 2 2v12q0 2-2 2H5q-2 0-2-2V6q0-2 2-2M3 10h18M3 15h18M10 10v10",
    "code": "m7 6-6 6 6 6M17 6l6 6-6 6M14 4l-4 16",
    "bug": "M7 10a5 5 0 0 1 10 0v6a5 5 0 0 1-10 0v-6M7 11h10m-5 0v10M3 9l4 2m-5 4h5m-4 5 4-2m14-9-4 2m5 4h-5m4 5-4-2M7 2l2 4m8-4-2 4",
    "language": "M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M2 12h20M12 2a16 16 0 0 0 0 20 16 16 0 0 0 0-20",
    "getting-started": "M3 4h18v16H3zM3 9h18M3 14h18M9 9v11",
    "model-fitting": "M3 19h18M3 19V4M5 16c6 0 6-11 15-11M5 13l3-2m5 3 3-2m1-3 3-1",
    "diagnostics": "M20 11.5V12a9 9 0 1 1-5.5-8.3M8 11l4 4 9-10",
    "visualization": "M4 4v16h17M8 16v-4m5 4V6m5 10V9",
    "simulation": "M3 7h3c6 0 6 10 12 10h3m-3-3 3 3-3 3M3 17h3q2 0 4-2m4-6q2-2 4-2h3m-3-3 3 3-3 3",
    "reproducibility": "M3 11a9 9 0 1 1 2 7M3 5v6h6M12 7v6l3 2",
    "waves": "M2 7q3-3 6 0t6 0q3-3 6 0l2 1M2 12q3-3 6 0t6 0q3-3 6 0l2 1M2 17q3-3 6 0t6 0q3-3 6 0l2 1",
}


def icon(name, size=18):
    return (f'<svg aria-hidden="true" width="{size}" height="{size}" viewBox="0 0 24 24" '
            'fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" '
            f'stroke-linejoin="round"><path d="{PATHS[name]}"/></svg>')


def contours():
    """Decorative bathymetry behind the title."""
    lines = ''.join(f'<use href="#isobath" x="{i*11}" y="{i*9}"/>' for i in range(19))
    return (f'<svg class="contours" aria-hidden="true" viewBox="0 0 1440 440" '
            'preserveAspectRatio="none" stroke="currentColor" fill="none" stroke-width="1">'
            '<defs><path id="isobath" d="M290 540 Q360 366 514 396 C710 428 670 250 837 270 '
            'S934 98 1160 123 S1250 -116 1540 -78"/></defs>'
            f'{lines}</svg>')
