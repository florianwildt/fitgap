"""Cut the app video from the simulator scenes (record.sh) into the YouTube Short and the App Store preview.

Usage: python3 scripts/video/cut.py <de|en> [youtube|appstore ...] [--reuse]   (--reuse keeps scene clips already built)
Input:  .local/video/raw/<lang>/*.mov (simctl recordings, variable frame rate)
Output: .local/video/out/FITgap-<lang>-<format>.mp4; stills and scene clips in .local/video/build/<lang>/
Needs ffmpeg and Google Chrome (stills from overlay.html); the music comes from make-music.py. Segment times refer to the current takes; after a
new take, read them again from the recording (e.g. ffmpeg freezedetect) and update SCENES.
"""
import subprocess
from concurrent.futures import ThreadPoolExecutor
import sys
import tempfile
from pathlib import Path
from urllib.parse import urlencode

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / '.local/video'
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
FPS, XFADE = 30, 0.4
INTRO_PACE = 1.3  # the intro animation (timed in overlay.html) plays this much slower; the rest holds its last state
REC_W, REC_H = 1320, 2868

FORMATS = {
    'youtube': dict(W=1080, H=1920, sw=820, sy=430, b=20),
    'appstore': dict(W=886, H=1920, sw=700, sy=400, b=16),
}

OSM = {'de': 'Routen © OpenStreetMap-Mitwirkende', 'en': 'Routes © OpenStreetMap contributors'}
TEXT = {
    'de': {
        'intro1': ('Lückenhafte Übertragung nach Apple Health', ''),
        'intro2': ('Lückenlose Übertragung mit FITgap', ''),
        'list': ('Alle Fahrten an einem Ort', 'Jede Fahrt mit ihrer Strecke'),
        'sources': ('Direkter Abruf beim Anbieter', 'Wahoo, Zwift, Hammerhead, Dropbox und intervals.icu'),
        'import': ('Import aus der Dateien-App', 'Für jede weitere FIT-Datei'),
        'photos': ('Fotos von unterwegs direkt auf der Strecke', 'Automatische Zuordnung anhand der Aufnahmezeit'),
        'map': ('Vollbildkarte mit Satellitenansicht', 'Fotos per Tipp in voller Größe'),
        'health': ('Vollständige Sicherung in Apple Health', 'Herzfrequenz, Leistung, Trittfrequenz, Runden und Route'),
        'stats': ('Dein Jahr im Überblick', 'Jahresziel, Vorjahresvergleich, Aktivitätskalender und Bestwerte'),
        'stats_store': ('Dein Jahr im Überblick', 'Kostenloser Test, danach Einmalkauf ohne Abo'),
        'end': ('Im App Store', 'Kostenloser Test mit 10 Aktivitäten. Danach Einmalkauf ohne Abo.'),
    },
    'en': {
        'intro1': ('Incomplete transfer to Apple Health', ''),
        'intro2': ('Complete transfer with FITgap', ''),
        'list': ('All your rides in one place', 'Every ride with its route'),
        'sources': ('Direct download from your provider', 'Wahoo, Zwift, Hammerhead, Dropbox and intervals.icu'),
        'import': ('Import from the Files app', 'For any other FIT file'),
        'photos': ('Photos from the road, right on the route', 'Matched automatically by capture time'),
        'map': ('Full-screen map with satellite view', 'Photos full size with a tap'),
        'health': ('Complete backup in Apple Health', 'Heart rate, power, cadence, laps and route'),
        'stats': ('Your year at a glance', 'Yearly goal, comparison with last year, activity calendar and records'),
        'stats_store': ('Your year at a glance', 'Free trial, then a one-time purchase without subscription'),
        'end': ('On the App Store', 'Free trial with 10 activities. Then a one-time purchase without subscription.'),
    },
}
MAP_SCENES = {'list', 'import', 'photos', 'map'}

# (caption, recording, [(start, end[, hold before, hold after]) in recording seconds][, options]) or (still, seconds).
# Holds repeat the first or last frame of a segment so viewers can read the caption and follow each step.
SCENES = {
    'youtube': [
        # After the intro the same order as the App Store preview, with more time for photos and statistics.
        ('intro', 11.0),
        ('list', '01-liste', [(0, 2.48, 0.8, 0.7)]),
        ('sources', '02-quellen', [(0, 1.5, 0.6, 0), (2.9, 5.5)]),
        ('photos', '04-fotos', [(0, 1.6, 1.0, 1.0), (7.7, 9.3, 0, 1.2)]),
        ('map', '04-fotos', [(12.8, 14.6, 0.4, 0.4), (19.45, 20.9, 0, 0.8), (25.5, 27.2, 0, 1.2), (31.95, 33.5, 0, 1.5)]),
        ('health', '05-health', [(6.4, 8.7, 0.4, 0.8), (18.75, 19.6, 0, 1.6)]),
        ('stats', '07-statistik-v2', [(6.2, 6.95, 0.8, 1.5), (13.93, 17.67, 0, 1.5), (24.03, 28.13, 0, 4.2)],
         {'pan': (13.4, 1.2)}),
        ('end', 5.0),
    ],
    'appstore': [
        ('list', '01-liste', [(0, 2.48, 0.8, 0.7)]),
        ('sources', '02-quellen', [(0, 1.5, 0.6, 0), (2.9, 5.5)]),
        ('photos', '04-fotos', [(0, 1.6, 0.6, 0.6), (7.7, 9.3, 0, 1.2)]),
        ('health', '05-health', [(6.4, 8.7, 0.4, 0.8), (18.75, 19.6, 0, 1.6)]),
        ('stats_store', '07-statistik', [(3.6, 6.2, 0.4, 1.2), (11.75, 14.5, 0, 1.0)]),
    ],
}


def run(cmd, quiet=False):
    subprocess.run(cmd, check=True, **(dict(stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) if quiet else {}))


def still(out, fmt, lang, **params):
    """Render one still of overlay.html at the format size."""
    f = FORMATS[fmt]
    query = urlencode(dict(w=f['W'], h=f['H'], lang=lang, sx=(f['W'] - f['sw']) // 2, sy=f['sy'], sw=f['sw'], b=f['b'],
                           **params))
    url = (ROOT / 'scripts/video/overlay.html').as_uri() + '?' + query
    # Parallel headless Chrome instances need their own profile; retry the rare failed start.
    for attempt in range(3):
        try:
            with tempfile.TemporaryDirectory() as profile:
                run([CHROME, '--headless', f'--user-data-dir={profile}', '--hide-scrollbars', '--force-device-scale-factor=1',
                     '--default-background-color=00000000', '--allow-file-access-from-files', f'--window-size={f["W"]},{f["H"]}', '--virtual-time-budget=2000',
                     f'--screenshot={out}', url], quiet=True)
            break
        except subprocess.CalledProcessError:
            if attempt == 2:
                raise
    # Headless Chrome may render a few pixels short; pad to the exact size.
    run(['ffmpeg', '-v', 'error', '-y', '-i', str(out), '-vf', f'pad={f["W"]}:{f["H"]}:0:0:color=0x00000000,format=rgba',
         str(out) + '.png'])
    Path(str(out) + '.png').replace(out)


def encode_args(out):
    return ['-c:v', 'libx264', '-preset', 'slow', '-crf', '16', '-pix_fmt', 'yuv420p', '-r', str(FPS), str(out)]


def app_clip(out, fmt, lang, caption, rec, segments, build, pan=None):
    """pan=(start, seconds): from that scene time on, move the visible part of the screen down to its bottom edge."""
    # A segment may start with another recording's name: ('07b-bestwerte', start, end, ...).
    segments = [(seg if isinstance(seg[0], str) else (rec, *seg)) for seg in segments]
    segments = [tuple(seg) + (0, 0)[len(seg) - 3:] for seg in segments]
    recs = list(dict.fromkeys(seg[0] for seg in segments))
    f = FORMATS[fmt]
    sx, vis = (f['W'] - f['sw']) // 2, f['H'] - f['sy']
    duration = sum(e - s + pre + post for _, s, e, pre, post in segments)
    head, sub = TEXT[lang][caption]
    cap = build / f'{fmt}-cap-{caption}.png'
    still(cap, fmt, lang, kind='caption', head=head, sub=sub, top=f['sy'] - f['b'],
          **({'note': OSM[lang]} if caption.split('_')[0] in MAP_SCENES else {}))
    # The recordings have a variable frame rate (a still screen writes no frames): make it constant before trimming.
    parts = ''
    for k, r in enumerate(recs):
        own = [i for i, seg in enumerate(segments) if seg[0] == r]
        parts += f'[{k + 3}:v]fps={FPS},split={len(own)}' + ''.join(f'[a{i}]' for i in own) + ';'
    parts += ''.join(f'[a{i}]trim={s}:{e},setpts=PTS-STARTPTS,tpad=start_mode=clone:start_duration={pre}:'
                     f'stop_mode=clone:stop_duration={post}[s{i}];' for i, (_, s, e, pre, post) in enumerate(segments))
    y = f"'(ih-oh)*(1-cos(PI*clip((t-{pan[0]})/{pan[1]},0,1)))/2'" if pan else 0
    chain = (parts + ''.join(f'[s{i}]' for i in range(len(segments))) + f'concat=n={len(segments)}:v=1:a=0,'
             f'scale={f["sw"]}:-2,crop={f["sw"]}:{vis}:0:{y},format=rgba[scr];'
             f'[1:v]crop={f["sw"]}:{vis}:{sx}:{f["sy"]},format=gray[m];[scr][m]alphamerge[sa];'
             f'[0:v][sa]overlay={sx}:{f["sy"]}[v1];[v1][2:v]overlay,format=yuv420p[v]')
    loop = lambda p: ['-loop', '1', '-t', f'{duration:.3f}', '-i', str(p)]
    run(['ffmpeg', '-v', 'error', '-y', *loop(build / f'{fmt}-bg.png'), *loop(build / f'{fmt}-mask.png'), *loop(cap),
         *[a for r in recs for a in ('-i', str(CACHE / f'raw/{lang}/{r}.mov'))], '-filter_complex', chain, '-map', '[v]',
         '-t', f'{duration:.3f}', *encode_args(out)])
    return duration


def still_clip(out, fmt, lang, kind, seconds, build):
    head, sub = TEXT[lang][kind]
    png = build / f'{fmt}-{kind}.png'
    still(png, fmt, lang, kind=kind if kind != 'end' else 'end', head=head, sub=sub,
          **({'note': OSM[lang]} if kind == 'end' else {}))
    run(['ffmpeg', '-v', 'error', '-y', '-loop', '1', '-t', str(seconds), '-i', str(png), '-vf', 'format=yuv420p',
         *encode_args(out)])
    return seconds


def intro_clip(out, fmt, lang, seconds, build):
    """Render the animated intro frame by frame (overlay.html, kind=intro) and encode it."""
    frames = build / f'{fmt}-intro'
    frames.mkdir(exist_ok=True)
    head, head2 = TEXT[lang]['intro1'][0], TEXT[lang]['intro2'][0]
    count = round(seconds * FPS)
    with ThreadPoolExecutor(8) as pool:
        list(pool.map(lambda n: still(frames / f'{n:04d}.png', fmt, lang, kind='intro', head=head, head2=head2,
                                      t=f'{n / FPS / INTRO_PACE:.4f}'), range(count)))
    run(['ffmpeg', '-v', 'error', '-y', '-framerate', str(FPS), '-i', str(frames / '%04d.png'), '-vf', 'format=yuv420p',
         *encode_args(out)])
    return count / FPS


def make(fmt, lang, reuse=False):
    build = CACHE / f'build/{lang}'
    build.mkdir(parents=True, exist_ok=True)
    still(build / f'{fmt}-bg.png', fmt, lang, kind='bg')
    still(build / f'{fmt}-mask.png', fmt, lang, kind='mask')
    clips, durations = [], []
    for i, scene in enumerate(SCENES[fmt]):
        out = build / f'{fmt}-{i:02d}-{scene[0]}.mp4'
        if reuse and out.exists():  # keep a scene rendered before (e.g. after a change to the music only)
            durations.append(float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of',
                                                   'csv=p=0', str(out)], capture_output=True, text=True).stdout))
        elif scene[0] == 'intro':
            durations.append(intro_clip(out, fmt, lang, scene[1], build))
        elif len(scene) == 2:
            durations.append(still_clip(out, fmt, lang, scene[0], scene[1], build))
        else:
            durations.append(app_clip(out, fmt, lang, *scene[:3], build, **(scene[3] if len(scene) > 3 else {})))
        clips.append(out)
    # Cross-fade the clips one after another and lay the generated music underneath (make-music.py).
    inputs = [a for c in clips for a in ('-i', str(c))]
    graph, last, offset = '', '[0:v]', 0.0
    for i in range(1, len(clips)):
        offset += durations[i - 1] - XFADE
        graph += f'{last}[{i}:v]xfade=transition=fade:duration={XFADE}:offset={offset:.3f}[x{i}];'
        last = f'[x{i}]'
    total = sum(durations) - XFADE * (len(clips) - 1)
    starts = [sum(durations[:i]) - XFADE * i for i in range(len(clips))]
    names = [scene[0] for scene in SCENES[fmt]]
    drop = f'{starts[1] + XFADE / 2:.3f}' if names[0] == 'intro' else '-'  # beat starts with the first app scene
    music = build / f'{fmt}-music.wav'
    run([sys.executable, str(ROOT / 'scripts/video/make-music.py'), str(music), f'{total:.3f}', drop,
         *([f'{starts[-1]:.3f}'] if names[-1] == 'end' else [])])
    final = CACHE / f'out/FITgap-{lang}-{fmt}.mp4'
    final.parent.mkdir(exist_ok=True)
    graph += f'[{len(clips)}:a]loudnorm=I=-16:TP=-1.5:LRA=11,aresample=48000,aformat=channel_layouts=stereo[a]'
    run(['ffmpeg', '-v', 'error', '-y', *inputs, '-i', str(music), '-filter_complex', graph, '-map', last, '-map', '[a]',
         '-c:a', 'aac', '-b:a', '256k', '-t', f'{total:.3f}', '-movflags', '+faststart', *encode_args(final)])
    print(f'{final.relative_to(ROOT)}  {total:.1f} s')


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != '--reuse']
    for fmt in args[1:] or FORMATS:
        make(fmt, args[0], reuse='--reuse' in sys.argv)
