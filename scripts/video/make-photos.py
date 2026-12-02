"""Give the ride photos the capture time and place of their ride (EXIF), for the simulator photo library.

Sources: .local/video/photos-source/<ride>-<n>.jpg (Unsplash License, see Konzept App-Video.md).
Plan: .local/video/photo-plan.json from generate-library.py. Output: .local/video/photos/*.jpg
Usage: <venv>/bin/python scripts/video/make-photos.py   (needs Pillow)
"""
import json
from collections import defaultdict
from datetime import datetime
from fractions import Fraction
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / '.local/video'


def dms(value):
    value = abs(value)
    degrees = int(value)
    minutes = int((value - degrees) * 60)
    seconds = Fraction(round((value - degrees - minutes / 60) * 3600 * 100), 100)
    return (Fraction(degrees), Fraction(minutes), seconds)


def main():
    out = CACHE / 'photos'
    out.mkdir(exist_ok=True)
    for old in out.glob('*.jpg'):
        old.unlink()
    counters = defaultdict(int)
    for slot in json.loads((CACHE / 'photo-plan.json').read_text()):
        counters[slot['ride']] += 1
        source = CACHE / f'photos-source/{slot["ride"]}-{counters[slot["ride"]]}.jpg'
        utc = datetime.fromisoformat(slot['utc'])
        offset = slot['offset']  # e.g. +0200
        local = utc.astimezone(datetime.strptime(offset, '%z').tzinfo)
        image = Image.open(source).convert('RGB')
        exif = Image.Exif()
        stamp = local.strftime('%Y:%m:%d %H:%M:%S')
        exif[0x0132] = stamp  # DateTime
        ifd = exif.get_ifd(0x8769)
        ifd[0x9003] = stamp  # DateTimeOriginal
        ifd[0x9004] = stamp  # DateTimeDigitized
        ifd[0x9011] = f'{offset[:3]}:{offset[3:]}'  # OffsetTimeOriginal
        gps = exif.get_ifd(0x8825)
        gps[1] = 'N' if slot['lat'] >= 0 else 'S'
        gps[2] = dms(slot['lat'])
        gps[3] = 'E' if slot['lon'] >= 0 else 'W'
        gps[4] = dms(slot['lon'])
        target = out / f'{slot["ride"]}-{counters[slot["ride"]]}.jpg'
        image.save(target, quality=88, exif=exif)
        print(target.name, stamp, offset, round(slot['lat'], 4), round(slot['lon'], 4))


if __name__ == '__main__':
    main()
