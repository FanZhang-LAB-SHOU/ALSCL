"""Icons shared by the English and Simplified Chinese pages."""

# Outlined icons share the text color. Decorative paths always have text labels.
PATHS = {
    "arrow": "M4 12h16m-6-6 6 6-6 6",
    "book": "M12 6Q7 3 2 5v14q5-2 10 1 5-3 10-1V5q-5-2-10 1v14",
    "bug": "M7 10a5 5 0 0 1 10 0v6a5 5 0 0 1-10 0v-6M7 11h10m-5 0v10M3 9l4 2m-5 4h5m-4 5 4-2m14-9-4 2m5 4h-5m4 5-4-2M7 2l2 4m8-4-2 4",
    "close": "M6 6l12 12M18 6 6 18",
    "code": "m7 6-6 6 6 6M17 6l6 6-6 6M14 4l-4 16",
    "diagnostics": "M20 11.5V12a9 9 0 1 1-5.5-8.3M8 11l4 4 9-10",
    "folder": "M3 7a2 2 0 0 1 2-2h4l2 2.5h8a2 2 0 0 1 2 2V17a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z",
    "getting-started": "M3 4h18v16H3zM3 9h18M3 14h18M9 9v11",
    "home": "M4 11.2 12 4l8 7.2V19a1 1 0 0 1-1 1h-4.5v-5.5h-5V20H5a1 1 0 0 1-1-1z",
    "language": "M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M2 12h20M12 2a16 16 0 0 0 0 20 16 16 0 0 0 0-20",
    "menu": "M4 7h16M4 12h16M4 17h16",
    "model-fitting": "M3 19h18M3 19V4M5 16c6 0 6-11 15-11M5 13l3-2m5 3 3-2m1-3 3-1",
    "moon": "M20.5 14.2A8.5 8.5 0 0 1 9.8 3.5a8.5 8.5 0 1 0 10.7 10.7z",
    "play": "M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M10 8.4v7.2l6-3.6z",
    "reproducibility": "M3 11a9 9 0 1 1 2 7M3 5v6h6M12 7v6l3 2",
    "search": "M17 10.5a6.5 6.5 0 1 1-13 0 6.5 6.5 0 1 1 13 0m-1.8 4.7L20.5 20.5",
    "simulation": "M3 7h3c6 0 6 10 12 10h3m-3-3 3 3-3 3M3 17h3q2 0 4-2m4-6q2-2 4-2h3m-3-3 3 3-3 3",
    "sun": "M16.5 12a4.5 4.5 0 1 1-9 0 4.5 4.5 0 1 1 9 0M12 2v2.4M12 19.6V22M2 12h2.4M19.6 12H22M4.9 4.9l1.7 1.7M17.4 17.4l1.7 1.7M4.9 19.1l1.7-1.7M17.4 6.6l1.7-1.7",
    "table": "M5 4h14q2 0 2 2v12q0 2-2 2H5q-2 0-2-2V6q0-2 2-2M3 10h18M3 15h18M10 10v10",
    "tag": "M12.2 3.5H5A1.5 1.5 0 0 0 3.5 5v7.2a2 2 0 0 0 .6 1.4l7.3 7.3a1.5 1.5 0 0 0 2.1 0l7.4-7.4a1.5 1.5 0 0 0 0-2.1l-7.3-7.3a2 2 0 0 0-1.4-.6M8 8h.01",
    "visualization": "M4 4v16h17M8 16v-4m5 4V6m5 10V9",
}


def icon(name, size=18):
    return (f'<svg class="icon-{name}" aria-hidden="true" width="{size}" height="{size}" viewBox="0 0 24 24" '
            'fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" '
            f'stroke-linejoin="round"><path d="{PATHS[name]}"/></svg>')
