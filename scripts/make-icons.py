#!/usr/bin/env python3
from pathlib import Path
paths={
'apps':'M12 12h16v16H12z M36 12h16v16H36z M12 36h16v16H12z M36 36h16v16H36z',
'windows':'M8 16h48v36H8z M8 25h48 M25 25v27',
'folder':'M7 17h20l6 7h24l-5 28H8z M8 24h48',
'media':'M25 42V14l25-5v28 M25 22l25-5 M25 42c0 11-17 13-17 4s17-13 17-4 M50 37c0 11-17 13-17 4s17-13 17-4',
'network':'M7 24Q32 3 57 24 M16 34Q32 20 48 34 M24 44q8-7 16 0 M32 52h0',
'bluetooth':'M30 7l17 15-30 23 M30 57l17-15-30-23 M30 7v50',
'bell':'M15 44h34l-5-8V25c0-17-24-17-24 0v11z M25 52q7 8 14 0 M32 7V4',
'clipboard':'M22 12H12v45h40V12H42 M23 7h18v12H23z M22 30h20 M22 40h20',
'settings':'M26 7h12l2 9 8-3 7 11-7 7 7 7-7 11-8-3-2 10H26l-2-10-8 3-7-11 7-7-7-7 7-11 8 3z M32 23a9 9 0 1 0 0 18a9 9 0 1 0 0-18',
'power':'M32 6v26 M19 15a22 22 0 1 0 26 0',
'sun':'M32 19a13 13 0 1 0 0 26a13 13 0 1 0 0-26 M32 4v7 M32 53v7 M4 32h7 M53 32h7 M12 12l5 5 M47 47l5 5 M12 52l5-5 M47 17l5-5',
'moon':'M43 7a25 25 0 1 0 14 34A25 25 0 0 1 43 7',
'volume':'M8 24h12l15-12v40L20 40H8z M43 22q10 10 0 20 M49 14q18 18 0 36',
'lock':'M17 28V18c0-19 30-19 30 0v10 M12 28h40v29H12z M32 39v9',
'keyboard':'M5 15h54v36H5z M13 24h2 M23 24h2 M33 24h2 M43 24h2 M51 24h0 M13 32h2 M23 32h2 M33 32h2 M43 32h8 M17 42h30',
'download':'M32 7v32 M20 28l12 12 12-12 M10 44v12h44V44',
'previous':'M14 13v38 M49 13L20 32l29 19z',
'next':'M50 13v38 M15 13l29 19-29 19z',
'close':'M16 16l32 32 M48 16L16 48',
'search':'M27 8a19 19 0 1 0 0 38a19 19 0 1 0 0-38 M42 42l15 15'
}
for name,path in paths.items():
 svg=f'''<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><defs><linearGradient id="g" x2="0" y2="1"><stop stop-color="#ffffff"/><stop offset=".48" stop-color="#c6f5ff"/><stop offset=".52" stop-color="#73b9ce"/><stop offset="1" stop-color="#efffff"/></linearGradient></defs><path d="{path}" fill="none" stroke="#195369" stroke-width="6.4" stroke-linecap="round" stroke-linejoin="round" opacity=".55" transform="translate(0 1)"/><path d="{path}" fill="none" stroke="url(#g)" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"/></svg>'''
 (Path(__file__).resolve().parents[1]/'assets/icons'/f'{name}.svg').write_text(svg)
