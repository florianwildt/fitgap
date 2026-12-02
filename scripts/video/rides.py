"""Synthetic rides for the app video: places, dates and sources. No real activity data.

Waypoints are (latitude, longitude) of public places; roads between them come from OpenStreetMap
routing (fetch-routes.py), © OpenStreetMap contributors, ODbL.
"""

# id, name, sport, source, local start (ISO with offset), waypoints, start altitude (m), climb profile
# profile: 'climb' rises to the end, 'pass' rises to the middle and falls again, 'rolling' stays near the start.
SHOWCASE = [
    ('capetown', "Chapman's Peak", 'cycling', 'wahoo', '2026-01-17T07:10:00+02:00',
     [(-34.0480, 18.3570), (-34.0890, 18.3600), (-34.1030, 18.3780), (-34.1390, 18.3290)], 20, 'pass', 160),
    ('greatocean', 'Great Ocean Road', 'cycling', 'hammerhead', '2026-02-08T17:00:00+11:00',
     [(-38.5418, 143.9744), (-38.6385, 143.8590), (-38.7570, 143.6700)], 10, 'rolling', 60),
    ('teide', 'Teide', 'cycling', 'wahoo', '2026-03-14T09:15:00+00:00',
     [(28.1567, -16.6370), (28.2236, -16.6250)], 1400, 'climb', 900),
    ('queenstown', 'Queenstown – Glenorchy', 'cycling', 'intervals', '2026-03-29T19:00:00+13:00',
     [(-45.0312, 168.6626), (-44.9800, 168.4700), (-44.8509, 168.3866)], 320, 'rolling', 80),
    ('formentor', 'Cap de Formentor', 'cycling', 'wahoo', '2026-04-11T09:00:00+02:00',
     [(39.9065, 3.0830), (39.9230, 3.1180), (39.9617, 3.2128)], 5, 'pass', 230),
    ('kyoto', 'Kyoto', 'cycling', 'dropbox', '2026-04-26T15:00:00+09:00',
     [(35.0094, 135.6668), (35.0394, 135.7292), (35.0270, 135.7980), (35.0037, 135.7788)], 40, 'rolling', 40),
    ('copenhagen', 'København', 'running', 'intervals', '2026-05-23T07:00:00+02:00',
     [(55.6867, 12.5630), (55.6950, 12.5760), (55.6880, 12.5900), (55.6760, 12.5690)], 5, 'rolling', 5),
    ('stelvio', 'Passo dello Stelvio', 'cycling', 'wahoo', '2026-07-04T08:00:00+02:00',
     [(46.6197, 10.5928), (46.5510, 10.5113), (46.5286, 10.4530)], 900, 'climb', 1860),
    ('trollstigen', 'Trollstigen', 'cycling', 'hammerhead', '2026-07-25T09:30:00+02:00',
     [(62.5675, 7.6870), (62.4565, 7.6650), (62.2980, 7.2630)], 10, 'pass', 850),
    ('trailridge', 'Trail Ridge Road', 'cycling', 'wahoo', '2026-08-15T07:00:00-06:00',
     [(40.3772, -105.5217), (40.4000, -105.6300), (40.4413, -105.7540)], 2290, 'climb', 1300),
    ('vancouver', 'Stanley Park', 'running', 'intervals', '2026-09-05T07:15:00-07:00',
     [(49.2900, -123.1300), (49.3040, -123.1440), (49.3000, -123.1560), (49.2920, -123.1350)], 5, 'rolling', 10),
    ('bigsur', 'Big Sur', 'cycling', 'wahoo', '2026-11-14T08:30:00-08:00',
     [(36.5552, -121.9233), (36.3715, -121.9017), (36.2704, -121.8081)], 20, 'rolling', 120),
    ('haivan', 'Hải Vân Pass', 'cycling', 'dropbox', '2026-11-01T14:00:00+07:00',
     [(16.0900, 108.1500), (16.1950, 108.1300), (16.2290, 108.0750)], 5, 'pass', 490),
    ('lisbon', 'Lisboa', 'running', 'intervals', '2026-11-07T08:00:00+00:00',
     [(38.6916, -9.2160), (38.6970, -9.1900), (38.7060, -9.1450)], 5, 'rolling', 10),
    ('patagonia', 'Torres del Paine', 'cycling', 'hammerhead', '2026-11-21T09:00:00-03:00',
     [(-51.7300, -72.5060), (-51.5684, -72.6172)], 10, 'rolling', 150),
]

# Start times are local; Asian and Pacific rides start late so the app (German time zone) shows a daytime start.

# Rides of the previous year on the same roads, for the year comparison.
REPEATS_2025 = {
    'formentor': '2025-04-19T09:00:00+02:00',
    'stelvio': '2025-07-12T08:00:00+02:00',
    'bigsur': '2025-09-27T08:30:00-07:00',
    'capetown': '2025-01-25T07:10:00+02:00',
    'copenhagen': '2025-06-14T07:00:00+02:00',
}

# The same Stelvio ride arrives a second time through Dropbox with fewer data streams (duplicate check).
DUPLICATE = ('stelvio', 'dropbox')

# Ride imported in the video from the Files app instead of arriving through its provider.
IMPORT = 'patagonia'

# Virtual rides in Watopia, which Zwift places in the Pacific near the Solomon Islands.
WATOPIA = (-11.6400, 166.9500)

# Photos during a ride, as fractions of the ride; files .local/video/photos-source/<ride>-<n>.jpg in this order.
PHOTOS = {'stelvio': (0.3, 0.55, 0.75, 0.95), 'capetown': (0.4, 0.75), 'formentor': (0.4, 0.85),
          'bigsur': (0.45, 0.8), 'trollstigen': (0.3, 0.6, 0.85)}
