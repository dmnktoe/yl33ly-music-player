import argparse
import hashlib
import json
import random
import re
import subprocess
import threading
import wave
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

HISTORY_DAYS = 430
SESSION_STARTS = [(7, 0.9), (12, 0.5), (16, 0.6), (18, 1.0), (21, 1.0), (23, 0.35)]
STEADY_DAYS = 30
STEADY_HOURS = (18, 21)
ARTIST_WEIGHTS = {
    "marlow": 5.2, "juno": 3.6, "coral": 3.2, "ines": 2.8, "mira": 2.4, "kiko": 2.0, "tides": 1.8,
    "motel": 1.5, "lantern": 1.3, "orchard": 1.1, "otto": 0.9, "harbour": 0.8, "various": 0.5,
}
FAVORITE_ALBUM = "slow-bloom"
FAVORITE_TRACK = "slow-bloom-1"


def seeded(name):
    return random.Random(int(hashlib.sha256(name.encode()).hexdigest()[:16], 16))


def iso(moment):
    return moment.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


class Demo:
    def __init__(self, source, now):
        data = json.loads(Path(source).read_text())
        self.now = now
        self.lyrics = data["lyrics"]
        self.stations = data["stations"]
        self.artists = {artist["id"]: artist for artist in data["artists"]}
        self.artists["various"] = {"id": "various", "name": "Various Artists", "bio": ""}
        self.albums = {album["id"]: album for album in data["albums"]}
        recent = data["recentlyAdded"]
        older = [name for name in self.albums if name not in recent]
        self.added = {name: now - timedelta(days=1 + index * 9) for index, name in enumerate(recent + older)}
        self.tracks = {}
        for album in data["albums"]:
            self.add_tracks(album)
        self.history = self.make_history()
        self.queue = {
            "entry": list(self.albums[FAVORITE_ALBUM]["tracks_ids"]), "current": FAVORITE_TRACK, "position": 55000,
        }
        self.playlists = {}
        for playlist in data["playlists"]:
            self.add_playlist(playlist, playlist["count"], "")
        for mix in data["mixes"]:
            day = now.strftime("%Y-%m-%d")
            comment = f"nb1:{mix['kind']}::{day}:demo:1\nnbui1:btn:{mix['glyph']}:{mix['tint']}:{mix['label']}"
            self.add_playlist(mix, 25, comment)

    def add_tracks(self, album):
        album["tracks_ids"] = []
        for number, title in enumerate(album["tracks"], 1):
            artist = album["artist"]
            if "|" in title:
                artist, title = title.split("|")
            identifier = f"{album['id']}-{number}"
            draw = seeded(identifier)
            duration = draw.randint(158, 288)
            loved = number in (1, 2) and album.get("starred") or draw.random() < 0.12
            self.tracks[identifier] = {
                "id": identifier, "title": title, "artist": artist, "album": album["id"], "track": number,
                "duration": duration, "bitRate": draw.randint(820, 1040), "bpm": draw.randint(78, 128),
                "starred": self.now - timedelta(days=draw.randint(2, 200)) if loved else None,
                "rating": 5 if loved else draw.choice([0, 0, 0, 3, 4]), "plays": 0, "played": None,
            }
            album["tracks_ids"].append(identifier)

    def make_history(self):
        records = []
        midnight = self.now.replace(hour=0, minute=0, second=0, microsecond=0)
        names = list(self.albums)
        for offset in range(HISTORY_DAYS, -1, -1):
            draw = seeded(f"day-{offset}")
            if offset > 45 and draw.random() < 0.07:
                continue
            taste = seeded(f"month-{offset // 30}")
            weights = [
                ARTIST_WEIGHTS[self.albums[name]["artist"]] * (0.5 + taste.random())
                * (1.8 if name == FAVORITE_ALBUM else 1) for name in names
            ]
            day = midnight - timedelta(days=offset)
            energy = 0.55 + 0.45 * draw.random() + (0.25 if day.weekday() >= 4 else 0) + (0.12 if offset < STEADY_DAYS else 0)
            length = (self.now - midnight) / timedelta(days=1) if offset == 0 else 1
            for hour, likelihood in SESSION_STARTS:
                is_steady = offset < STEADY_DAYS and hour in STEADY_HOURS
                if not is_steady and draw.random() > likelihood * energy:
                    continue
                moment = day + timedelta(hours=hour, minutes=draw.randint(0, 55)) * length
                album = self.albums[draw.choices(names, weights)[0]]
                for index in range(draw.randint(3, 8)):
                    if index and draw.random() < 0.35:
                        album = self.albums[draw.choices(names, weights)[0]]
                    choices = album["tracks_ids"]
                    track = draw.choices(choices, [1 / (place + 1.5) for place in range(len(choices))])[0]
                    if draw.random() < 0.04:
                        track = FAVORITE_TRACK
                    records.append((moment, track))
                    moment += timedelta(seconds=self.tracks[track]["duration"] + 4)
        last = self.now - timedelta(minutes=24)
        records = [record for record in records if record[0] < last]
        for index, name in enumerate(["slow-bloom-3", "slow-bloom-2", FAVORITE_TRACK]):
            records.append((last + timedelta(minutes=index * 5), name))
        records.sort()
        for moment, name in records:
            self.tracks[name]["plays"] += 1
            self.tracks[name]["played"] = moment
        return [
            {"id": index, "mediaFileId": name, "submissionTime": int(moment.timestamp())}
            for index, (moment, name) in enumerate(records, 1)
        ]

    def add_playlist(self, playlist, count, comment):
        pools = [list(self.albums[name]["tracks_ids"]) for name in playlist["albums"]]
        songs = []
        while len(songs) < count and any(pools):
            songs += [pool.pop(0) for pool in pools if pool]
        self.playlists[playlist["id"]] = {
            "id": playlist["id"], "name": playlist["name"], "songs": songs[:count], "comment": comment,
            "changed": self.now - timedelta(days=len(self.playlists)),
        }

    def artist_json(self, identifier):
        artist = self.artists[identifier]
        albums = [album for album in self.albums.values() if album["artist"] == identifier]
        payload = {
            "id": identifier, "name": artist["name"], "albumCount": len(albums), "coverArt": f"ar-{identifier}",
            "roles": ["albumartist", "artist"],
        }
        if artist.get("starred"):
            payload["starred"] = iso(self.now - timedelta(days=30))
        return payload

    def album_json(self, album):
        songs = [self.tracks[name] for name in album["tracks_ids"]]
        played = max((song["played"] for song in songs if song["played"]), default=None)
        reference = {"id": album["artist"], "name": self.artists[album["artist"]]["name"]}
        payload = {
            "id": album["id"], "name": album["name"], "artist": reference["name"], "artistId": reference["id"],
            "displayArtist": reference["name"], "artists": [reference], "coverArt": f"al-{album['id']}",
            "songCount": len(songs), "duration": sum(song["duration"] for song in songs),
            "playCount": sum(song["plays"] for song in songs), "year": album["year"], "genre": album["genre"],
            "genres": [{"name": album["genre"]}], "created": iso(self.added[album["id"]]),
            "isCompilation": album["artist"] == "various",
        }
        if played:
            payload["played"] = iso(played)
        if album.get("starred"):
            payload["starred"] = iso(self.added[album["id"]])
        return payload

    def song_json(self, identifier):
        song = self.tracks[identifier]
        album = self.albums[song["album"]]
        artist = {"id": song["artist"], "name": self.artists[song["artist"]]["name"]}
        owner = {"id": album["artist"], "name": self.artists[album["artist"]]["name"]}
        payload = {
            "id": identifier, "title": song["title"], "album": album["name"], "albumId": album["id"],
            "artist": artist["name"], "artistId": artist["id"], "displayArtist": artist["name"], "artists": [artist],
            "displayAlbumArtist": owner["name"], "albumArtists": [owner], "track": song["track"], "discNumber": 1,
            "year": album["year"], "genre": album["genre"], "genres": [{"name": album["genre"]}],
            "coverArt": f"al-{album['id']}", "duration": song["duration"], "size": song["duration"] * song["bitRate"] * 125,
            "suffix": "flac", "contentType": "audio/flac", "bitRate": song["bitRate"], "bitDepth": 16,
            "samplingRate": 44100, "channelCount": 2, "bpm": song["bpm"], "playCount": song["plays"],
            "path": f"{owner['name']}/{album['name']}/{song['track']:02} {song['title']}.flac",
            "created": iso(self.added[album["id"]]), "userRating": song["rating"],
        }
        if song["played"]:
            payload["played"] = iso(song["played"])
        if song["starred"]:
            payload["starred"] = iso(song["starred"])
        return payload

    def playlist_json(self, playlist, entries=False):
        songs = [self.song_json(name) for name in playlist["songs"]]
        payload = {
            "id": playlist["id"], "name": playlist["name"], "owner": "demo", "public": False, "songCount": len(songs),
            "duration": sum(song["duration"] for song in songs), "created": iso(playlist["changed"]),
            "changed": iso(playlist["changed"]), "coverArt": f"pl-{playlist['id']}", "comment": playlist["comment"],
        }
        if entries:
            payload["entry"] = songs
        return payload

    def lyrics_json(self, identifier):
        song = self.tracks[identifier]
        step = (song["duration"] - 16) * 1000 // len(self.lyrics)
        lines = [{"start": 8000 + index * step, "value": line} for index, line in enumerate(self.lyrics)]
        return {"structuredLyrics": [{
            "lang": "eng", "synced": True, "displayArtist": self.artists[song["artist"]]["name"],
            "displayTitle": song["title"], "line": lines,
        }]}

    def respond(self, endpoint, query):
        def value(name, default=""):
            return query.get(name, [default])[0]

        def page(items, size, offset):
            start = int(value(offset, "0"))
            return items[start:start + int(value(size, "20"))]

        identifier = value("id")
        if endpoint == "getOpenSubsonicExtensions":
            return {"openSubsonicExtensions": [{"name": "songLyrics", "versions": [1]}, {"name": "formPost", "versions": [1]}]}
        if endpoint == "getMusicFolders":
            return {"musicFolders": {"musicFolder": [{"id": 1, "name": "Music"}]}}
        if endpoint in ("getScanStatus", "startScan"):
            return {"scanStatus": {"scanning": False, "count": len(self.tracks), "lastScan": iso(self.now)}}
        if endpoint == "getArtists":
            sections = {}
            for name in sorted(self.artists, key=lambda name: self.artists[name]["name"]):
                sections.setdefault(self.artists[name]["name"][0], []).append(self.artist_json(name))
            index = [{"name": letter, "artist": artists} for letter, artists in sections.items()]
            return {"artists": {"ignoredArticles": "The", "index": index}}
        if endpoint == "getArtist":
            albums = [self.album_json(album) for album in self.albums.values() if album["artist"] == identifier]
            return {"artist": {**self.artist_json(identifier), "album": albums}}
        if endpoint == "getArtistInfo2":
            others = [name for name in self.artists if name not in (identifier, "various")][:6]
            similar = [{"id": name, "name": self.artists[name]["name"]} for name in others]
            return {"artistInfo2": {"biography": self.artists[identifier]["bio"], "similarArtist": similar}}
        if endpoint == "getGenres":
            genres = {}
            for album in self.albums.values():
                counts = genres.setdefault(album["genre"], [0, 0])
                counts[0] += len(album["tracks_ids"])
                counts[1] += 1
            return {"genres": {"genre": [
                {"value": name, "songCount": songs, "albumCount": albums} for name, (songs, albums) in sorted(genres.items())
            ]}}
        if endpoint == "getAlbumList2":
            albums = [self.album_json(album) for album in self.albums.values()]
            keys = {"newest": "created", "recent": "played", "frequent": "playCount"}
            kind = value("type")
            if kind in keys:
                albums.sort(key=lambda album: album.get(keys[kind], ""), reverse=True)
            if kind == "starred":
                albums = [album for album in albums if "starred" in album]
            return {"albumList2": {"album": page(albums, "size", "offset")}}
        if endpoint == "getAlbum":
            album = self.albums[identifier]
            return {"album": {**self.album_json(album), "song": [self.song_json(name) for name in album["tracks_ids"]]}}
        if endpoint == "getSong":
            return {"song": self.song_json(identifier)}
        if endpoint == "search3":
            text = value("query").strip('"').lower()
            songs = [name for name, song in self.tracks.items() if text in song["title"].lower()]
            albums = [album for album in self.albums.values() if text in album["name"].lower()]
            artists = [name for name, artist in self.artists.items() if text in artist["name"].lower()]
            return {"searchResult3": {
                "song": [self.song_json(name) for name in page(songs, "songCount", "songOffset")],
                "album": [self.album_json(album) for album in page(albums, "albumCount", "albumOffset")],
                "artist": [self.artist_json(name) for name in page(artists, "artistCount", "artistOffset")],
            }}
        if endpoint in ("getRandomSongs", "getSimilarSongs2"):
            names = seeded(identifier or "random").sample(list(self.tracks), 50)
            key = "randomSongs" if endpoint == "getRandomSongs" else "similarSongs2"
            return {key: {"song": [self.song_json(name) for name in names]}}
        if endpoint == "getStarred2":
            return {"starred2": {
                "song": [self.song_json(name) for name, song in self.tracks.items() if song["starred"]],
                "album": [self.album_json(album) for album in self.albums.values() if album.get("starred")],
                "artist": [self.artist_json(name) for name, artist in self.artists.items() if artist.get("starred")],
            }}
        if endpoint == "getPlaylists":
            return {"playlists": {"playlist": [self.playlist_json(playlist) for playlist in self.playlists.values()]}}
        if endpoint == "getPlaylist":
            return {"playlist": self.playlist_json(self.playlists[identifier], entries=True)}
        if endpoint == "getInternetRadioStations":
            return {"internetRadioStations": {"internetRadioStation": [
                {**station, "streamUrl": f"http://localhost/{station['id']}"} for station in self.stations
            ]}}
        if endpoint == "getLyricsBySongId":
            return {"lyricsList": self.lyrics_json(identifier)}
        if endpoint == "getPlayQueue":
            entries = [self.song_json(name) for name in self.queue["entry"]]
            return {"playQueue": {**self.queue, "entry": entries, "changed": iso(self.now)}} if entries else {}
        if endpoint == "savePlayQueue":
            self.queue = {"entry": query.get("id", []), "current": value("current"), "position": int(value("position", "0"))}
        return {}


class Audio:
    def __init__(self, folder):
        self.folder = Path(folder)
        self.folder.mkdir(parents=True, exist_ok=True)
        self.lock = threading.Lock()

    def file(self, seconds):
        target = self.folder / f"silence-{seconds}.flac"
        with self.lock:
            if not target.exists():
                source = target.with_suffix(".wav")
                with wave.open(str(source), "wb") as output:
                    output.setnchannels(2)
                    output.setsampwidth(2)
                    output.setframerate(44100)
                    output.writeframes(bytes(4 * 44100 * seconds))
                subprocess.run(["afconvert", "-f", "flac", "-d", "flac", str(source), str(target)], check=True)
                source.unlink()
        return target


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    demo = None
    audio = None
    artwork = None

    def do_GET(self):
        self.answer(b"")

    def do_POST(self):
        self.answer(self.rfile.read(int(self.headers.get("Content-Length", 0))))

    def answer(self, body):
        url = urlsplit(self.path)
        form = "" if self.headers.get("Content-Type", "").startswith("application/json") else body.decode()
        query = parse_qs(f"{url.query}&{form}", keep_blank_values=True)
        endpoint = url.path.rsplit("/", 1)[-1].removesuffix(".view")
        try:
            if url.path.endswith("/auth/login"):
                self.send_json({"token": "demo"})
            elif url.path.endswith("/api/scrobble"):
                start, end = int(query["_start"][0]), int(query["_end"][0])
                since = int(query.get("from", ["0"])[0])
                self.send_json([record for record in self.demo.history if record["submissionTime"] >= since][start:end])
            elif endpoint == "getCoverArt":
                self.send_bytes(self.cover(query["id"][0]).read_bytes(), "image/jpeg")
            elif endpoint in ("stream", "download"):
                song = self.demo.tracks[query["id"][0]]
                self.send_bytes(self.audio.file(song["duration"]).read_bytes(), "audio/flac")
            else:
                payload = {
                    "status": "ok", "version": "1.16.1", "type": "navidrome", "serverVersion": "0.65.0 (demo)",
                    "openSubsonic": True, **self.demo.respond(endpoint, query),
                }
                self.send_json({"subsonic-response": payload})
        except KeyError:
            error = {"code": 70, "message": "Not found"}
            self.send_json({"subsonic-response": {"status": "failed", "version": "1.16.1", "error": error}})

    def cover(self, identifier):
        kind, name = identifier.split("-", 1)
        if kind == "pl":
            kind, name = "al", self.demo.tracks[self.demo.playlists[name]["songs"][0]]["album"]
        path = Path(self.artwork) / f"{kind}-{name}.jpg"
        if not path.exists():
            raise KeyError(identifier)
        return path

    def send_json(self, value):
        self.send_bytes(json.dumps(value).encode(), "application/json")

    def send_bytes(self, data, kind):
        total = len(data)
        wanted = re.fullmatch(r"bytes=(\d+)-(\d*)", self.headers.get("Range", ""))
        if wanted and int(wanted[1]) < total:
            first = int(wanted[1])
            last = min(int(wanted[2] or total - 1), total - 1)
            data = data[first:last + 1]
            self.send_response(206)
            self.send_header("Content-Range", f"bytes {first}-{last}/{total}")
        else:
            self.send_response(200)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Accept-Ranges", "bytes")
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *arguments):
        pass


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--artwork", required=True)
    parser.add_argument("--audio", required=True)
    parser.add_argument("--port", type=int, default=4533)
    arguments = parser.parse_args()
    Handler.demo = Demo(Path(__file__).with_name("library.json"), datetime.now().astimezone())
    Handler.audio = Audio(arguments.audio)
    Handler.artwork = arguments.artwork
    print(f"http://localhost:{arguments.port}, user demo, password demo", flush=True)
    ThreadingHTTPServer(("127.0.0.1", arguments.port), Handler).serve_forever()


if __name__ == "__main__":
    main()
