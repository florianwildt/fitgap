"""Build a synthetic FITgap library for the app video: FIT files plus activities.json.

Synthetic values only (speed, heart rate, power, cadence, altitude follow simple formulas); routes come from
fetch-routes.py. Output: .local/video/library/FITgap (copied into the simulator by seed-simulator.sh) and
.local/video/photo-plan.json (capture time and place for the ride photos).
Usage: <venv>/bin/python scripts/video/generate-library.py   (needs garmin-fit-sdk)
"""
import hashlib
import json
import math
import random
import shutil
from datetime import datetime, timedelta, timezone
from pathlib import Path

from garmin_fit_sdk import Decoder, Encoder, Profile, Stream, FIT_EPOCH_S

from rides import DUPLICATE, IMPORT, PHOTOS, REPEATS_2025, SHOWCASE, WATOPIA

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / '.local/video'
OUT = CACHE / 'library/FITgap'
REFERENCE = datetime(2001, 1, 1, tzinfo=timezone.utc).timestamp()  # Swift JSONEncoder default date
SEMICIRCLES = 2 ** 31 / 180
MANUFACTURER = {'wahoo': 'wahoo_fitness', 'hammerhead': 'hammerhead', 'zwift': 'zwift',
                'intervals': 'garmin', 'dropbox': 'wahoo_fitness'}
PRODUCT = {'wahoo': 'ELEMNT ROAM', 'hammerhead': 'Karoo', 'zwift': 'Zwift', 'intervals': 'Forerunner',
           'dropbox': 'ELEMNT BOLT'}


def haversine(a, b):
    lat1, lon1, lat2, lon2 = map(math.radians, (*a, *b))
    h = math.sin((lat2 - lat1) / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin((lon2 - lon1) / 2) ** 2
    return 2 * 6_371_000 * math.asin(math.sqrt(h))


class Path2D:
    def __init__(self, points):
        self.points = points
        self.cumulative = [0.0]
        for a, b in zip(points, points[1:]):
            self.cumulative.append(self.cumulative[-1] + haversine(a, b))
        self.length = self.cumulative[-1]
        self.index = 0

    def at(self, distance):
        distance = min(max(distance, 0), self.length)
        while self.index > 0 and self.cumulative[self.index] > distance:
            self.index -= 1
        while self.index < len(self.points) - 2 and self.cumulative[self.index + 1] < distance:
            self.index += 1
        a, b = self.points[self.index], self.points[self.index + 1]
        span = self.cumulative[self.index + 1] - self.cumulative[self.index]
        part = (distance - self.cumulative[self.index]) / span if span else 0
        return a[0] + (b[0] - a[0]) * part, a[1] + (b[1] - a[1]) * part


def watopia_loop(seed, length):
    lat0, lon0 = WATOPIA
    phase = seed % 7 * 0.9
    shape = [(math.cos(t) * (1 + 0.25 * math.sin(3 * t + phase) + 0.1 * math.cos(5 * t)),
              math.sin(t) * (1 + 0.18 * math.sin(4 * t + phase)))
             for t in (2 * math.pi * i / 1500 for i in range(1501))]
    unit_length = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(shape, shape[1:]))
    scale = length / unit_length  # metres per shape unit
    return [(lat0 + y * scale / 111_320, lon0 + x * scale / (111_320 * math.cos(math.radians(lat0))))
            for x, y in shape]


def altitude(profile, base, gain, fraction):
    if profile == 'climb':
        return base + gain * fraction ** 1.15
    if profile == 'pass':
        return base + gain * math.sin(math.pi * fraction) ** 0.9
    return base + gain * (0.5 - 0.5 * math.cos(2 * math.pi * fraction * 3)) * (0.6 + 0.4 * math.sin(7 * fraction))


def simulate(path, sport, profile, base, gain, rng, laps=1):
    """One sample per second along the path; returns records, lap boundaries (seconds) and totals."""
    total = path.length * laps
    lap_marks, records = [], []
    distance, second, power_smooth, hr, drift = 0.0, 0, 150.0, 95.0, 0.0
    previous_alt = altitude(profile, base, gain, 0)
    lap_every = 1000 if sport == 'running' else 10_000
    next_lap = lap_every
    while distance < total:
        fraction = distance / total
        alt = altitude(profile, base, gain, (distance % path.length) / path.length if laps > 1 else fraction)
        grade = (alt - previous_alt) / max(1.0, records and records[-1]['speed'] or 1.0)
        previous_alt = alt
        # Slowly drifting pace keeps the speed colours of the route calm instead of striped.
        drift = 0.985 * drift + rng.gauss(0, 0.012 if sport == 'running' else 0.04)
        if sport == 'running':
            speed = max(2.4, 3.1 - grade * 6 + drift)
            power, cadence = None, round(84 + rng.gauss(0, 1.5))
            target_hr = 146 + grade * 300 + 10 * fraction
        else:
            speed = min(16.5, max(3.0, 8.8 - grade * 95 + drift))
            power_target = min(380, max(0, 190 + grade * 700 + rng.gauss(0, 18)))
            if grade < -0.03:
                power_target = rng.uniform(0, 40)
            power_smooth += (power_target - power_smooth) * 0.25
            power = round(power_smooth)
            cadence = round(max(0, (74 if grade > 0.04 else 88) + rng.gauss(0, 3))) if power > 30 else 0
            target_hr = 92 + power_smooth * 0.24 + 8 * fraction
        hr += (target_hr - hr) * 0.04
        lat, lon = path.at(distance % path.length if laps > 1 else distance)
        records.append({'second': second, 'lat': lat, 'lon': lon, 'alt': alt, 'distance': distance,
                        'speed': speed, 'hr': round(hr + rng.gauss(0, 0.6)), 'cadence': cadence, 'power': power,
                        'temperature': round(18 + 4 * math.sin(math.pi * fraction) - (alt - base) / 180)})
        distance += speed
        second += 1
        if distance >= next_lap:
            lap_marks.append(second)
            next_lap += lap_every
    return records, lap_marks


def encode(ride_id, name, sport, source, start, records, lap_marks, strip=()):
    start_s = int(start.timestamp()) - FIT_EPOCH_S
    encoder = Encoder()

    def write(kind, **fields):
        encoder.write_mesg({'mesg_num': Profile['mesg_num'][kind.upper()], **fields})

    manufacturer = MANUFACTURER[source]
    write('file_id', type='activity', manufacturer=manufacturer, product=1, serial_number=1000 + len(ride_id),
          time_created=start_s)
    write('device_info', timestamp=start_s, device_index='creator', manufacturer=manufacturer, product=1,
          serial_number=1000 + len(ride_id), product_name=PRODUCT[source], software_version=1.0)
    write('event', timestamp=start_s, event='timer', event_type='start', event_group=0)
    virtual = source == 'zwift'
    for r in records:
        fields = dict(timestamp=start_s + r['second'], position_lat=round(r['lat'] * SEMICIRCLES),
                      position_long=round(r['lon'] * SEMICIRCLES), distance=r['distance'],
                      enhanced_speed=r['speed'], enhanced_altitude=r['alt'], heart_rate=r['hr'])
        if 'cadence' not in strip:
            fields['cadence'] = r['cadence']
        if r['power'] is not None and 'power' not in strip:
            fields['power'] = r['power']
        if not virtual:
            fields['temperature'] = r['temperature']
        write('record', **fields)
    end_s = start_s + records[-1]['second']
    write('event', timestamp=end_s, event='timer', event_type='stop_all', event_group=0)

    def summary(first, last):
        part = records[first:last + 1]
        moving = part[-1]['second'] - part[0]['second'] or 1
        ascent = sum(max(0, b['alt'] - a['alt']) for a, b in zip(part, part[1:]))
        descent = sum(max(0, a['alt'] - b['alt']) for a, b in zip(part, part[1:]))
        dist = part[-1]['distance'] - part[0]['distance']
        values = dict(timestamp=start_s + part[-1]['second'], start_time=start_s + part[0]['second'],
                      total_elapsed_time=moving, total_timer_time=moving, total_distance=dist,
                      total_ascent=round(ascent), total_descent=round(descent),
                      enhanced_avg_speed=dist / moving, enhanced_max_speed=max(p['speed'] for p in part),
                      avg_heart_rate=round(sum(p['hr'] for p in part) / len(part)), max_heart_rate=max(p['hr'] for p in part),
                      total_calories=round(moving / 3600 * (620 if sport == 'cycling' else 700)))
        if 'cadence' not in strip:
            moving_cadence = [p['cadence'] for p in part if p['cadence']]
            values.update(avg_cadence=round(sum(moving_cadence) / max(1, len(moving_cadence))),
                          max_cadence=max(moving_cadence, default=0))
        powers = [p['power'] for p in part if p['power'] is not None]
        if powers and 'power' not in strip:
            values.update(avg_power=round(sum(powers) / len(powers)), max_power=max(powers))
        return values

    bounds = [0] + [m for m in lap_marks if m < len(records) - 30] + [len(records) - 1]
    for index, (first, last) in enumerate(zip(bounds, bounds[1:])):
        write('lap', message_index=index, event='lap', event_type='stop',
              lap_trigger='distance' if index < len(bounds) - 2 else 'session_end', **summary(first, last))
    sub_sport = 'virtual_activity' if virtual else ('road' if sport == 'cycling' else 'street')
    write('session', message_index=0, event='session', event_type='stop', sport=sport, sub_sport=sub_sport,
          first_lap_index=0, num_laps=len(bounds) - 1, **summary(0, len(records) - 1))
    write('activity', timestamp=end_s, total_timer_time=end_s - start_s, num_sessions=1, type='manual',
          event='activity', event_type='stop', local_timestamp=end_s + int(start.utcoffset().total_seconds()))
    data = encoder.close()
    messages, errors = Decoder(Stream.from_byte_array(bytearray(data))).read()
    assert not errors, errors
    return data, end_s - start_s


def key_filename(source, remote_id):
    return hashlib.sha256(json.dumps([source, remote_id], separators=(',', ':')).encode()).hexdigest() + '.fit'


def main():
    if OUT.exists():
        shutil.rmtree(OUT)
    (OUT / 'Files').mkdir(parents=True)
    activities, photo_plan = [], []

    def add(source, remote_id, name, start, data, duration):
        filename = key_filename(source, remote_id)
        (OUT / 'Files' / filename).write_bytes(data)
        activities.append({
            'source': source, 'remoteID': remote_id, 'name': name,
            'date': start.timestamp() - REFERENCE, 'duration': duration, 'status': 'available',
            'receipt': {'key': {'source': source, 'id': remote_id}, 'sha256': hashlib.sha256(data).hexdigest(),
                        'byteCount': len(data), 'checkedAt': datetime.now(timezone.utc).timestamp() - REFERENCE}})

    routes = {ride[0]: json.loads((CACHE / f'routes/{ride[0]}.json').read_text()) for ride in SHOWCASE}
    for ride_id, name, sport, source, iso, _, base, profile, gain in SHOWCASE:
        path = Path2D(routes[ride_id]['points'])
        starts = [(iso, '')] + ([(REPEATS_2025[ride_id], '-2025')] if ride_id in REPEATS_2025 else [])
        for when, suffix in starts:
            rng = random.Random(ride_id + suffix)
            start = datetime.fromisoformat(when)
            records, laps = simulate(path, sport, profile, base, gain, rng)
            data, duration = encode(ride_id, name, sport, source, start, records, laps)
            if not suffix and ride_id == IMPORT:
                # Held back for the import scene: copied into the Files app, not into the library.
                (CACHE / 'import').mkdir(exist_ok=True)
                (CACHE / f'import/{name}.fit').write_bytes(data)
            else:
                add(source, f'video-{ride_id}{suffix}', name, start, data, duration)
            if not suffix:
                for fraction in PHOTOS.get(ride_id, ()):
                    sample = records[int(len(records) * fraction)]
                    photo_plan.append({'ride': ride_id, 'name': name, 'lat': sample['lat'], 'lon': sample['lon'],
                                       'utc': (start + timedelta(seconds=sample['second'])).astimezone(timezone.utc).isoformat(),
                                       'offset': start.strftime('%z')})
            if not suffix and ride_id == DUPLICATE[0]:
                data, duration = encode(ride_id, name, sport, DUPLICATE[1], start, records, laps, strip=('power', 'cadence'))
                add(DUPLICATE[1], f'video-{ride_id}-copy', name, start, data, duration)

    # Indoor season in Watopia: two to three rides a week in winter, fewer in summer; a little more in 2026.
    # Separate generators: which days have a ride must not shift when the simulation draws change.
    days = random.Random('watopia-days')
    day = datetime(2025, 1, 2, 18, 30, tzinfo=timezone(timedelta(hours=1)))
    last = datetime(2026, 10, 31, 23, 0, tzinfo=timezone(timedelta(hours=1)))
    count = 0
    while day <= last:
        winter = day.month in (1, 2, 3, 10, 11, 12)
        more = 1.25 if day.year == 2026 else 1.0
        if days.random() < (0.27 if winter else 0.12) * more:
            count += 1
            length = days.choice([12_400, 16_000, 20_000])
            laps = days.choice([2, 2, 3])
            gain = days.choice([40, 90, 160])
            start = day + timedelta(minutes=days.randint(-40, 60))
            path = Path2D(watopia_loop(count, length))
            records, marks = simulate(path, 'cycling', 'rolling', 20, gain, random.Random(f'watopia-{count}'), laps=laps)
            data, duration = encode('zwift', 'Zwift – Watopia', 'cycling', 'zwift', start, records, marks)
            add('zwift', f'video-zwift-{count}', 'Zwift – Watopia', start, data, duration)
        day += timedelta(days=1)

    activities.sort(key=lambda a: a['date'], reverse=True)
    (OUT / 'activities.json').write_text(json.dumps({'version': 1, 'activities': activities}))
    (CACHE / 'photo-plan.json').write_text(json.dumps(photo_plan, indent=1, ensure_ascii=False))
    size = sum(f.stat().st_size for f in (OUT / 'Files').iterdir())
    print(f'{len(activities)} activities ({count} Zwift), {size / 1e6:.1f} MB, {len(photo_plan)} photo slots')


if __name__ == '__main__':
    main()
