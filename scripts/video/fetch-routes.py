"""Fetch road geometry for the video rides from the public OSRM demo server (OpenStreetMap data, ODbL).

Only the waypoints in rides.py are sent. Results are cached in .local/video/routes and not committed.
Usage: python3 scripts/video/fetch-routes.py
"""
import json
import time
import urllib.request
from pathlib import Path

from rides import SHOWCASE

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / '.local/video/routes'


def fetch(waypoints):
    coords = ';'.join(f'{lon:.5f},{lat:.5f}' for lat, lon in waypoints)
    url = f'https://router.project-osrm.org/route/v1/driving/{coords}?overview=full&geometries=geojson'
    request = urllib.request.Request(url, headers={'User-Agent': 'fitgap-video-tooling/1.0'})
    with urllib.request.urlopen(request, timeout=30) as response:
        data = json.load(response)
    assert data['code'] == 'Ok', data
    route = data['routes'][0]
    return {'distance': route['distance'], 'points': [(lat, lon) for lon, lat in route['geometry']['coordinates']]}


if __name__ == '__main__':
    CACHE.mkdir(parents=True, exist_ok=True)
    for ride in SHOWCASE:
        target = CACHE / f'{ride[0]}.json'
        if target.exists():
            continue
        route = fetch(ride[5])
        target.write_text(json.dumps(route))
        print(f'{ride[0]}: {route["distance"] / 1000:.1f} km, {len(route["points"])} points')
        time.sleep(1.2)  # demo server policy: at most one request per second
