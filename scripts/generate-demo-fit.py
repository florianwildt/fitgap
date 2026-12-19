"""Development-only generation/validation using the official garmin-fit-sdk 21.218.0.

Follows https://developer.garmin.com/fit/articles/cookbook/encoding_activity_files.html
"recovery" and "endurance" are synthetic: made-up loops in the open South Pacific with invented, repeatable values.
"tempo" is a real virtual ride in Zwift, contributed by the developer. Only its measurement series, laps and pause are
taken over, at a made-up date; device, serial number, developer fields, calories and provider data are left out.
Its positions belong to the game world. The original is not part of the repository:
    generate-demo-fit.py --ride <original.fit>   (without it the bundled tempo file stays as it is)
"""
import argparse
from datetime import datetime, timezone
import hashlib
import math
import random
from pathlib import Path
from garmin_fit_sdk import Encoder, Decoder, Stream, Profile, FIT_EPOCH_S, __version__

ROOT = Path(__file__).resolve().parents[1] / 'Sources/FITgapCore/Resources/Demo'
# Name, start, seconds, metres, hills (position as share of the ride, height in m), heart rate, power.
SAMPLES = [
    ('recovery', '2026-06-15T07:00:00+00:00', 1800, 10800, [(0.3, 12), (0.7, 18)], 120, 140),
    ('endurance', '2026-06-13T09:30:00+00:00', 3600, 28800, [(0.2, 35), (0.5, 55), (0.8, 30)], 145, 195),
]
RIDE = ('tempo', '2026-06-10T17:15:00+00:00')
STEP = 5
# Centre and shape phase of each made-up loop (degrees); open ocean around 30° S, 140° W.
LOOPS = {'recovery': (-30.00, -140.00, 0.0), 'endurance': (-30.05, -139.85, 1.3)}
SEMICIRCLES = 2 ** 31 / 180


def route(name, distance, fractions):
    """Positions at the given fractions of a closed, wavy loop whose length is the ride distance."""
    lat0, lon0, phase = LOOPS[name]
    shape = [(math.cos(t) * (1 + 0.22 * math.sin(3 * t + phase) + 0.08 * math.cos(5 * t)),
              math.sin(t) * (1 + 0.22 * math.sin(3 * t + phase) + 0.08 * math.cos(5 * t)))
             for t in (2 * math.pi * i / 2000 for i in range(2001))]
    lengths = [0.0]
    for (x0, y0), (x1, y1) in zip(shape, shape[1:]):
        lengths.append(lengths[-1] + math.hypot(x1 - x0, y1 - y0))
    scale = distance / lengths[-1]  # metres per shape unit
    result, index = [], 0
    for fraction in fractions:
        target = fraction * lengths[-1]
        while index < len(lengths) - 2 and lengths[index + 1] < target:
            index += 1
        part = (target - lengths[index]) / max(lengths[index + 1] - lengths[index], 1e-12)
        x = shape[index][0] + (shape[index + 1][0] - shape[index][0]) * part
        y = shape[index][1] + (shape[index + 1][1] - shape[index][1]) * part
        lat = lat0 + y * scale / 111_320
        lon = lon0 + x * scale / (111_320 * math.cos(math.radians(lat0)))
        result.append((round(lat * SEMICIRCLES), round(lon * SEMICIRCLES)))
    return result


def encode(name, start, records, laps, pauses, ascent, descent):
    """One file from records with `second` offsets; totals follow from the records."""
    encoder = Encoder()

    def write(kind, **fields):
        encoder.write_mesg({'mesg_num': Profile['mesg_num'][kind.upper()], **fields})

    write('file_id', type='activity', manufacturer='development', product=0, serial_number=1, time_created=start)
    write('device_info', timestamp=start, device_index='creator', manufacturer='development',
          product=0, serial_number=1, product_name='FITgap Demo', software_version=0.2)
    write('event', timestamp=start, event='timer', event_type='start', event_group=0)
    stops = dict(pauses)
    for record in records:
        fields = {k: v for k, v in record.items() if k != 'second' and v is not None}
        write('record', timestamp=start + record['second'], **fields)
        if record['second'] in stops:
            write('event', timestamp=start + record['second'], event='timer', event_type='stop_all', event_group=0)
            write('event', timestamp=start + stops[record['second']], event='timer', event_type='start', event_group=0)
    elapsed = records[-1]['second']
    end = start + elapsed
    write('event', timestamp=end, event='timer', event_type='stop_all', event_group=0)

    def summary(first, last):
        part = [r for r in records if first <= r['second'] <= last]
        paused = sum(b - a for a, b in pauses if first <= a and b <= last)
        timer = last - first - paused
        distance = part[-1]['distance'] - part[0]['distance']

        def values(key):
            return [r[key] for r in part if r.get(key) is not None]
        fields = dict(timestamp=start + last, start_time=start + first, total_elapsed_time=last - first, total_timer_time=timer,
                      total_distance=distance, enhanced_avg_speed=distance / timer, enhanced_max_speed=max(values('enhanced_speed')),
                      sport='cycling', sub_sport='virtual_activity')
        for key, short in [('heart_rate', 'heart_rate'), ('cadence', 'cadence'), ('power', 'power')]:
            found = values(key)
            if found:
                fields[f'avg_{short}'] = round(sum(found) / len(found))
                fields[f'max_{short}'] = max(found)
        return fields
    for index, (first, last) in enumerate(laps):
        write('lap', message_index=index, event='lap', event_type='stop',
              lap_trigger='session_end' if index == len(laps) - 1 else 'manual', **summary(first, last))
    whole = summary(0, elapsed)
    write('session', message_index=0, event='session', event_type='stop', first_lap_index=0, num_laps=len(laps),
          total_ascent=ascent, total_descent=descent, **whole)
    write('activity', timestamp=end, total_timer_time=whole['total_timer_time'], num_sessions=1,
          type='manual', event='activity', event_type='stop')
    ROOT.mkdir(parents=True, exist_ok=True)
    (ROOT / f'FITgap-Demo-{name}.fit').write_bytes(encoder.close())


def fit_time(iso):
    return int(datetime.fromisoformat(iso).timestamp()) - FIT_EPOCH_S


def generate(sample):
    """Invented but plausible: slower and harder uphill, heart rate following the power with a delay."""
    name, iso, duration, distance, hills, hr, watts = sample
    noise = random.Random(name)
    width = 0.09

    def altitude(x):
        return 100 + sum(h * math.exp(-((x - at) / width) ** 2) for at, h in hills)

    seconds = list(range(0, duration + 1, STEP))
    slopes = [altitude(s / duration + 0.002) - altitude(s / duration - 0.002) for s in seconds]
    steep = max(map(abs, slopes))
    speeds, powers, drift = [], [], 0.0
    for second, slope in zip(seconds, slopes):
        drift = 0.9 * drift + noise.gauss(0, 0.02)
        rolling = min(1, (second + 20) / 60)
        speeds.append(rolling * (1 - 0.3 * slope / steep + drift))
        powers.append(max(0, round(watts * rolling * (1 + 0.28 * slope / steep + 1.5 * drift + noise.gauss(0, 0.03)))))
    travelled = [0.0]
    for a, b in zip(speeds, speeds[1:]):
        travelled.append(travelled[-1] + (a + b) / 2)
    scale = distance / travelled[-1]
    pulse, records = hr - 35.0, []
    positions = route(name, distance, [t / travelled[-1] for t in travelled])
    for i, second in enumerate(seconds):
        pulse += (hr + 0.22 * (powers[i] - watts) + 6 * second / duration - pulse) * 0.06
        records.append(dict(second=second, position_lat=positions[i][0], position_long=positions[i][1],
                            distance=round(travelled[i] * scale, 2), enhanced_speed=round(speeds[i] * scale / STEP, 3),
                            enhanced_altitude=round(altitude(second / duration), 1), heart_rate=round(pulse + noise.gauss(0, 0.6)),
                            cadence=round(86 - 8 * slopes[i] / steep + noise.gauss(0, 1.2)), power=powers[i]))
    records[-1]['distance'] = distance
    ascent = sum(h for _, h in hills)
    encode(name, fit_time(iso), records, [(0, duration)], [], ascent, ascent)


def generate_ride(original):
    name, iso = RIDE
    messages, errors = Decoder(Stream.from_file(str(original))).read()
    assert not errors, errors
    source, session = messages['record_mesgs'], messages['session_mesgs'][0]
    first = source[0]['timestamp']
    records, pauses = [], []
    for message in source:
        second = int((message['timestamp'] - first).total_seconds())
        if records and second - records[-1]['second'] > 10:
            pauses.append((records[-1]['second'], second))
        records.append(dict(second=second, **{key: message.get(key) for key in (
            'position_lat', 'position_long', 'distance', 'enhanced_speed', 'enhanced_altitude', 'heart_rate', 'cadence', 'power')}))
    for record in records:
        if not record['heart_rate']:
            record['heart_rate'] = None  # strap not connected yet
    offset = records[0]['distance']
    for record in records:
        record['distance'] = round(record['distance'] - offset, 2)
    last = records[-1]['second']
    cuts = sorted({min(last, max(0, int((lap['start_time'] - first).total_seconds()))) for lap in messages['lap_mesgs']} | {0, last})
    laps = [(a, b) for a, b in zip(cuts, cuts[1:]) if b - a >= 5]
    encode(name, fit_time(iso), records, laps, pauses, session.get('total_ascent', 0), session.get('total_descent', 0))


def validate(name, iso):
    path = ROOT / f'FITgap-Demo-{name}.fit'
    decoder = Decoder(Stream.from_file(str(path)))
    assert decoder.is_fit() and decoder.check_integrity(), f'CRC/header failed: {path}'
    messages, errors = Decoder(Stream.from_file(str(path))).read()
    assert not errors, errors
    # Nothing but the messages written above: no developer fields, user profile or sensor details.
    assert set(messages) == {f'{k}_mesgs' for k in ['file_id', 'device_info', 'event', 'record', 'lap', 'session', 'activity']}, set(messages)
    assert {m.get('serial_number') for m in messages['file_id_mesgs'] + messages['device_info_mesgs']} == {1}
    assert all(m['manufacturer'] == 'development' for m in messages['file_id_mesgs'] + messages['device_info_mesgs'])
    session, records = messages['session_mesgs'][0], messages['record_mesgs']
    allowed = {'timestamp', 'position_lat', 'position_long', 'distance', 'enhanced_speed', 'speed', 'enhanced_altitude', 'altitude',
               'heart_rate', 'cadence', 'power'}
    assert all(set(r) <= allowed for r in records), {k for r in records for k in r if k not in allowed}
    start = datetime.fromisoformat(iso)
    assert session['start_time'] == records[0]['timestamp'] == start
    assert all(m['timestamp'].date() == start.date() for kind in messages.values() for m in kind if 'timestamp' in m)
    assert records[-1]['timestamp'] == session['timestamp']
    assert abs(records[-1]['distance'] - session['total_distance']) < 0.02
    assert len({r['heart_rate'] for r in records if 'heart_rate' in r}) > 10 and len({r['power'] for r in records}) > 10
    print(f'{path.name}: SDK {__version__}, CRC/decode OK, {len(records)} records, {len(messages["lap_mesgs"])} laps, '
          f'{session["total_distance"]} m / {session["total_timer_time"]} s of {session["total_elapsed_time"]} s / '
          f'{session["total_ascent"]} m, HR {session["avg_heart_rate"]}/{session["max_heart_rate"]}, '
          f'W {session["avg_power"]}/{session["max_power"]}, rpm {session["avg_cadence"]}/{session["max_cadence"]}, '
          f'speed {session["enhanced_avg_speed"]}/{session["enhanced_max_speed"]}, descent {session["total_descent"]}, {path.stat().st_size} bytes, '
          f'SHA256 {hashlib.sha256(path.read_bytes()).hexdigest()}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--validate-only', action='store_true')
    parser.add_argument('--ride', type=Path, help='original of the tempo ride; never commit it')
    args = parser.parse_args()
    if not args.validate_only:
        for sample in SAMPLES:
            generate(sample)
        if args.ride:
            generate_ride(args.ride)
    for name, iso in [sample[:2] for sample in SAMPLES] + [RIDE]:
        validate(name, iso)
