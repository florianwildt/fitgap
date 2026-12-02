"""Cut the app video from the simulator scenes (record.sh) into the YouTube Short and the App Store preview.

Usage: python3 scripts/video/cut.py <de|en> [youtube|appstore ...]
Input:  .local/video/raw/<lang>/*.mov (simctl recordings, variable frame rate)
Output: .local/video/out/FITgap-<lang>-<format>.mp4; stills and scene clips in .local/video/build/<lang>/
Needs ffmpeg and Google Chrome (stills from overlay.html). Segment times refer to the current takes; after a
new take, read them again from the recording (e.g. ffmpeg freezedetect) and update SCENES.
"""
import subprocess
import sys
from pathlib import Path
from urllib.parse import urlencode

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / '.local/video'
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
FPS, XFADE = 30, 0.3
REC_W, REC_H = 1320, 2868

FORMATS = {
    'youtube': dict(W=1080, H=1920, sw=820, sy=430, b=20),
    'appstore': dict(W=886, H=1920, sw=700, sy=400, b=16),
}

OSM = {'de': 'Routen © OpenStreetMap-Mitwirkende', 'en': 'Routes © OpenStreetMap contributors'}
TEXT = {
    'de': {
        'intro1': ('Viele Apps übertragen nur eine Zusammenfassung.', ''),
        'intro2': ('FITgap schließt die Lücke.', ''),
        'list': ('Deine Fahrten. Vollständig in Apple Health.', ''),
        'sources': ('Alle Quellen an einem Ort', 'Original-FIT-Dateien von Wahoo, Zwift, Hammerhead, Dropbox und intervals.icu'),
        'import': ('Oder jede FIT-Datei importieren', 'Direkt aus der Dateien-App'),
        'photos': ('Die ganze Route – mit deinen Fotos', 'Karte im Vollbild, Standard oder Satellit'),
        'health': ('Komplett nach Apple Health', 'Herzfrequenz, Leistung, Trittfrequenz, Runden und Route'),
        'dup': ('Keine doppelten Trainings', 'Liegt eine Fahrt bei mehreren Quellen, sichert FITgap sie nur einmal – mit den meisten Messreihen.'),
        'stats': ('Dein Jahr auf einen Blick', 'Jahresziel, Vergleich zum Vorjahr und Aktivitätskalender'),
        'stats_store': ('Dein Jahr auf einen Blick', 'Kostenlos testen – danach Einmalkauf, kein Abo'),
        'end': ('Im App Store', 'Kostenlos testen: 10 Aktivitäten. Danach Einmalkauf, kein Abo.'),
    },
    'en': {
        'intro1': ('Many apps only transfer a summary.', ''),
        'intro2': ('FITgap closes the gap.', ''),
        'list': ('Your rides. Complete in Apple Health.', ''),
        'sources': ('All sources in one place', 'Original FIT files from Wahoo, Zwift, Hammerhead, Dropbox and intervals.icu'),
        'import': ('Or import any FIT file', 'Straight from the Files app'),
        'photos': ('The whole route – with your photos', 'Full-screen map, standard or satellite'),
        'health': ('Complete in Apple Health', 'Heart rate, power, cadence, laps and route'),
        'dup': ('No duplicate workouts', 'If a ride comes from several sources, FITgap saves it once – with the most data.'),
        'stats': ('Your year at a glance', 'Yearly goal, comparison with last year and activity calendar'),
        'stats_store': ('Your year at a glance', 'Try it free – then a one-time purchase, no subscription'),
        'end': ('On the App Store', 'Try free: 10 activities. Then a one-time purchase, no subscription.'),
    },
}
MAP_SCENES = {'list', 'import', 'photos'}

# (caption, recording, [(start, end) in recording seconds], hold last frame seconds) or (still, seconds)
SCENES = {
    'youtube': [
        ('intro1', 2.8), ('intro2', 2.8),
        ('list', '01-liste', [(0, 2.48), (5.31, 7.98)], 0),
        ('sources', '02-quellen', [(0, 1.2), (2.9, 6.3)], 0),
        ('import', '03-import', [(1.6, 2.75), (7.55, 8.1), (10.6, 11.4), (16.85, 18.2), (28.5, 29.23)], 0.9),
        ('photos', '04-fotos', [(0, 1.6), (7.7, 9.3), (13.75, 14.6), (19.3, 20.8), (25.5, 27.2), (31.95, 33.5)], 0),
        ('health', '05-health', [(6.2, 9.6), (18.75, 20.6)], 0),
        ('dup', '05-health', [(21.6, 22.3), (26.6, 29.7)], 0.6),
        ('stats', '07-statistik', [(4.0, 6.2), (11.75, 15.6), (22.15, 25.6)], 0),
        ('end', 4.0),
    ],
    'appstore': [
        ('list', '01-liste', [(0, 2.48)], 0.5),
        ('sources', '02-quellen', [(0, 0.6), (2.9, 5.4)], 0),
        ('import', '03-import', [(7.55, 8.0), (10.6, 11.2), (16.85, 18.2), (28.5, 29.23)], 0.5),
        ('photos', '04-fotos', [(0, 1.5), (7.7, 9.0), (19.3, 20.6), (25.5, 27.0)], 0),
        ('health', '05-health', [(6.6, 9.6), (18.75, 20.3)], 0),
        ('dup', '05-health', [(26.6, 29.7)], 0.3),
        ('stats_store', '07-statistik', [(4.0, 6.0), (11.75, 14.9)], 0.3),
    ],
}


def run(cmd):
    subprocess.run(cmd, check=True)


def still(out, fmt, lang, **params):
    """Render one still of overlay.html at the format size."""
    f = FORMATS[fmt]
    query = urlencode(dict(w=f['W'], h=f['H'], lang=lang, sx=(f['W'] - f['sw']) // 2, sy=f['sy'], sw=f['sw'], b=f['b'],
                           **params))
    url = (ROOT / 'scripts/video/overlay.html').as_uri() + '?' + query
    run([CHROME, '--headless', '--hide-scrollbars', '--force-device-scale-factor=1', '--default-background-color=00000000',
         '--allow-file-access-from-files', f'--window-size={f["W"]},{f["H"]}', '--virtual-time-budget=2000',
         f'--screenshot={out}', url])
    # Headless Chrome may render a few pixels short; pad to the exact size.
    run(['ffmpeg', '-v', 'error', '-y', '-i', str(out), '-vf', f'pad={f["W"]}:{f["H"]}:0:0:color=0x00000000,format=rgba',
         str(out) + '.png'])
    Path(str(out) + '.png').replace(out)


def encode_args(out):
    return ['-c:v', 'libx264', '-preset', 'slow', '-crf', '16', '-pix_fmt', 'yuv420p', '-r', str(FPS), str(out)]


def app_clip(out, fmt, lang, caption, rec, segments, hold, build):
    f = FORMATS[fmt]
    sx, vis = (f['W'] - f['sw']) // 2, f['H'] - f['sy']
    duration = sum(e - s for s, e in segments) + hold
    head, sub = TEXT[lang][caption]
    cap = build / f'{fmt}-cap-{caption}.png'
    still(cap, fmt, lang, kind='caption', head=head, sub=sub, top=f['sy'] - f['b'],
          **({'note': OSM[lang]} if caption.split('_')[0] in MAP_SCENES else {}))
    # The recordings have a variable frame rate (a still screen writes no frames): make it constant before trimming.
    parts = f'[0:v]fps={FPS},split={len(segments)}' + ''.join(f'[a{i}]' for i in range(len(segments))) + ';'
    parts += ''.join(f'[a{i}]trim={s}:{e},setpts=PTS-STARTPTS[s{i}];' for i, (s, e) in enumerate(segments))
    chain = (parts + ''.join(f'[s{i}]' for i in range(len(segments))) + f'concat=n={len(segments)}:v=1:a=0,'
             f'tpad=stop_mode=clone:stop_duration={hold},scale={f["sw"]}:-2,crop={f["sw"]}:{vis}:0:0,format=rgba[scr];'
             f'[2:v]crop={f["sw"]}:{vis}:{sx}:{f["sy"]},format=gray[m];[scr][m]alphamerge[sa];'
             f'[1:v][sa]overlay={sx}:{f["sy"]}[v1];[v1][3:v]overlay,format=yuv420p[v]')
    loop = lambda p: ['-loop', '1', '-t', f'{duration:.3f}', '-i', str(p)]
    run(['ffmpeg', '-v', 'error', '-y', '-i', str(CACHE / f'raw/{lang}/{rec}.mov'), *loop(build / f'{fmt}-bg.png'),
         *loop(build / f'{fmt}-mask.png'), *loop(cap), '-filter_complex', chain, '-map', '[v]', '-t', f'{duration:.3f}',
         *encode_args(out)])
    return duration


def still_clip(out, fmt, lang, kind, seconds, build):
    head, sub = TEXT[lang][kind]
    png = build / f'{fmt}-{kind}.png'
    still(png, fmt, lang, kind=kind if kind != 'end' else 'end', head=head, sub=sub,
          **({'note': OSM[lang]} if kind == 'end' else {}))
    run(['ffmpeg', '-v', 'error', '-y', '-loop', '1', '-t', str(seconds), '-i', str(png), '-vf', 'format=yuv420p',
         *encode_args(out)])
    return seconds


def make(fmt, lang):
    build = CACHE / f'build/{lang}'
    build.mkdir(parents=True, exist_ok=True)
    still(build / f'{fmt}-bg.png', fmt, lang, kind='bg')
    still(build / f'{fmt}-mask.png', fmt, lang, kind='mask')
    clips, durations = [], []
    for i, scene in enumerate(SCENES[fmt]):
        out = build / f'{fmt}-{i:02d}-{scene[0]}.mp4'
        if len(scene) == 2:
            durations.append(still_clip(out, fmt, lang, scene[0], scene[1], build))
        else:
            durations.append(app_clip(out, fmt, lang, *scene, build))
        clips.append(out)
    # Cross-fade the clips one after another and add a silent stereo track (music comes later).
    inputs = [a for c in clips for a in ('-i', str(c))]
    graph, last, offset = '', '[0:v]', 0.0
    for i in range(1, len(clips)):
        offset += durations[i - 1] - XFADE
        graph += f'{last}[{i}:v]xfade=transition=fade:duration={XFADE}:offset={offset:.3f}[x{i}];'
        last = f'[x{i}]'
    total = sum(durations) - XFADE * (len(clips) - 1)
    final = CACHE / f'out/FITgap-{lang}-{fmt}.mp4'
    final.parent.mkdir(exist_ok=True)
    run(['ffmpeg', '-v', 'error', '-y', *inputs, '-f', 'lavfi', '-t', f'{total:.3f}', '-i', 'anullsrc=r=48000:cl=stereo',
         '-filter_complex', graph.rstrip(';'), '-map', last, '-map', f'{len(clips)}:a', '-c:a', 'aac', '-b:a', '256k',
         '-shortest', '-movflags', '+faststart', *encode_args(final)])
    print(f'{final.relative_to(ROOT)}  {total:.1f} s')


if __name__ == '__main__':
    lang = sys.argv[1]
    for fmt in sys.argv[2:] or FORMATS:
        make(fmt, lang)
