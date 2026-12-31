#!/usr/bin/env python3
"""store_upload.py 시험. 가짜 App Store Connect만 쓰고 진짜에는 접속하지 않는다: python3 ci_scripts/test_store_upload.py"""
import base64
import hashlib
import http.server
import json
import os
import struct
import subprocess
import tempfile
import threading
import unittest
import urllib.parse

import store_upload as up

os.environ["no_proxy"] = "127.0.0.1"   # Xcode Cloud는 HTTP_PROXY를 켜 둔다
LARGE, MEDIUM = (1320, 2868), (1206, 2622)


def png(text, pixels):
    return b"\x89PNG\r\n\x1a\n" + b"\0\0\0\rIHDR" + struct.pack(">II", *pixels) + text.encode()


class Fake:
    """메모리에 든 App Store Connect. 쓰기 요청을 writes에 모은다"""

    def __init__(self, state="PREPARE_FOR_SUBMISSION", limit=10):
        self.state, self.limit = state, limit
        self.images, self.placements, self.writes = {}, [], []   # placements: [id, 언어, 자리, 이미지]
        self.serial, self.uploads, self.reject = 0, {}, None
        fake = self

        class Handler(http.server.BaseHTTPRequestHandler):
            def log_message(self, *_):
                pass

            def handle_any(self):
                url = urllib.parse.urlsplit(self.path)
                body = self.rfile.read(int(self.headers.get("Content-Length") or 0))
                if not url.path.startswith("/upload/"):
                    assert self.headers["Authorization"].startswith("Bearer ")
                    fake.token = self.headers["Authorization"][7:]
                status, answer = fake.answer(self.command, url.path, dict(urllib.parse.parse_qsl(url.query)), body)
                data = b"" if answer is None else json.dumps(answer).encode()
                self.send_response(status)
                self.send_header("Content-Length", str(len(data)))
                self.end_headers()
                self.wfile.write(data)

            do_GET = do_POST = do_PATCH = do_DELETE = do_PUT = handle_any

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.base = f"http://127.0.0.1:{self.server.server_port}"
        threading.Thread(target=self.server.serve_forever, daemon=True).start()

    def new_id(self):
        self.serial += 1
        return f"id{self.serial}"

    def hang(self, locale, group, marks):
        for mark in marks:
            image = self.new_id()
            self.images[image] = {"referenceName": mark, "state": "APPROVED"}
            self.placements.append([self.new_id(), "loc-" + locale, group, image])

    def shown(self, locale, group):
        return [self.images[p[3]]["referenceName"] for p in self.placements if p[1:3] == ["loc-" + locale, group]]

    def answer(self, method, path, query, raw):
        parts = path.strip("/").split("/")
        body = json.loads(raw) if raw and method != "PUT" else None
        if method == "PUT":
            self.uploads.setdefault(parts[1], {})[int(parts[2])] = raw
            return 200, None
        if method != "GET":
            self.writes.append((method, parts[1]))
        image = lambda i: {"type": "appAssetLibraryImages", "id": i, "attributes": self.images[i]}
        if path == "/v1/apps/1/appStoreVersions":
            return 200, {"data": [{"id": "v", "attributes": {
                "versionString": "1.4", "appVersionState": self.state, "createdDate": "2026-12-30"}}]}
        if path == "/v1/appStoreVersions/v/appStoreVersionLocalizations":
            return 200, {"data": [{"id": "loc-" + l, "attributes": {"locale": l}} for l in ("ko", "en-US", "ja")]}
        if path == "/v1/appAssetLibraryRefData":
            spec = lambda i, p: {"specId": i, "dimensions": {
                "minWidth": p[0], "maxWidth": p[0], "minHeight": p[1], "maxHeight": p[1]}}
            return 200, {"data": [{"id": "1", "attributes": {
                "features": [{"featureId": "APP_STORE_VERSIONS", "placementPolicies": [{
                    "placementType": up.TYPE, "groupLimits": [{"groupIds": ["IPHONE_L", "IPHONE_M"], "maxCount": self.limit}]}]}],
                "imageSpecs": [spec("a", LARGE), spec("b", MEDIUM)],
                "placementTypes": [{"placementTypeId": up.TYPE, "specMappings": [
                    {"placementGroupId": "IPHONE_L", "specs": ["a"]}, {"placementGroupId": "IPHONE_M", "specs": ["b"]},
                    {"placementGroupId": "OTHER", "specs": ["a"]}]}]}}]}
        if parts[1] == "appStoreVersionLocalizations":
            rows = [p for p in self.placements if p[1] == parts[2] and p[2] == query["filter[placementGroup]"]]
            half = len(rows) // 2 if "page" not in query else 0   # 두 쪽으로 나눠 준다
            page = rows[half and 0:half] if half else rows[len(rows) // 2:] if "page" in query else rows
            query["page"] = 2
            links = {"next": f"{self.base}{path}?{urllib.parse.urlencode(query)}"} if half else {}
            return 200, {"data": [{"id": p[0], "relationships": {"image": {"data": {"id": p[3]}}}} for p in page],
                         "included": [image(p[3]) for p in page], "links": links}
        if path == "/v1/apps/1/assetLibrary":
            return 200, {"data": {"id": "1"}}
        if path == "/v1/appAssetLibraries/1/images":
            return 200, {"data": [image(i) for i, a in self.images.items() if a["referenceName"] == query["filter[referenceName]"]]}
        if parts[1] == "appAssetLibraryImages":
            if method == "POST":
                new, a = self.new_id(), body["data"]["attributes"]
                half = a["fileSize"] // 2
                self.images[new] = dict(a, state="AWAITING_UPLOAD", uploadOperations=[
                    {"method": "PUT", "url": f"{self.base}/upload/{new}/{o}", "offset": o, "length": n,
                     "requestHeaders": [{"name": "Content-Type", "value": "image/png"}]}
                    for o, n in ((0, half), (half, a["fileSize"] - half))])
                return 201, {"data": image(new)}
            found = self.images[parts[2]]
            if method == "PATCH":
                sent = b"".join(self.uploads[parts[2]][o] for o in sorted(self.uploads[parts[2]]))
                assert found["referenceName"].endswith(hashlib.sha256(sent).hexdigest()[:20])
                found["state"] = "FAILED" if self.reject and self.reject in found["referenceName"] else "PREPARE_FOR_SUBMISSION"
            if method == "DELETE":
                del self.images[parts[2]]
                return 204, None
            return 200, {"data": image(parts[2])}
        if parts[1] == "appAssetLibraryPlacements":
            if method == "DELETE":
                self.placements = [p for p in self.placements if p[0] != parts[2]]
                return 204, None
            to, group = body["data"]["relationships"], body["data"]["attributes"]["placementGroup"]
            place = to["appStoreVersionLocalization"]["data"]["id"]
            if sum(p[1:3] == [place, group] for p in self.placements) >= self.limit:
                return 409, {"errors": [{"code": "LIMIT", "detail": "too many"}]}
            new = self.new_id()
            self.placements.append([new, place, group, to["image"]["data"]["id"]])
            return 201, {"data": {"id": new}}
        if parts[1] == "appAssetLibraryPlacementOrderingRequests":
            order = [p["id"] for p in body["data"]["relationships"]["orderedPlacements"]["data"]]
            self.placements.sort(key=lambda p: order.index(p[0]) if p[0] in order else -1)
            return 201, {"data": {"id": "o"}}
        return 404, {"errors": [{"code": "NOT_FOUND", "detail": path}]}


class StoreUploadTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.key = subprocess.run(
            ["openssl", "genpkey", "-algorithm", "EC", "-pkeyopt", "ec_paramgen_curve:P-256"],
            capture_output=True, text=True, check=True).stdout

    def groups(self, texts, languages=("ko", "en"), sizes=(("large", LARGE), ("medium", MEDIUM)), name="{}_0_ABC.png"):
        """xcresulttool이 꺼내 준 폴더를 흉내 낸다"""
        folder, items = tempfile.mkdtemp(), [{"exportedFileName": "x.txt", "suggestedHumanReadableName": "로그_0_A.txt"}]
        for language in languages:
            for size, pixels in sizes:
                for index, text in enumerate(texts, 1):
                    label = f"{language}-{index}-shot{index}-blue-{size}.png"
                    with open(os.path.join(folder, label), "wb") as file:
                        file.write(png(f"{language}{text}", pixels))
                    items.append({"exportedFileName": label, "suggestedHumanReadableName": name.format(label[:-4])})
        with open(os.path.join(folder, "manifest.json"), "w") as file:
            json.dump([{"attachments": items}], file)
        return up.read_pictures(folder, list(languages))

    def go(self, fake, groups, mode="on"):
        lines = []
        asc = up.Asc("KEY", "ISSUER", self.key, fake.base)
        config = {"mode": mode, "app": "1", "locales": {"ko": "ko", "en": "en-US"}}
        fake.writes.clear()
        try:
            up.run(config, groups, asc, lines.append)
        finally:
            self.assertNotIn(self.key[40:80], "\n".join(lines))
        return lines

    def marks(self, groups, language="ko", size="large"):
        return [s["mark"] for s in groups[(language, size)]]

    def test_first_upload_then_nothing_until_a_picture_changes(self):
        fake = Fake()
        fake.hang("ko", "IPHONE_L", [None, None, None])
        fake.hang("ja", "IPHONE_L", ["그대로"])
        first = self.groups("abc")
        self.go(fake, first)
        self.assertEqual(fake.shown("ko", "IPHONE_L"), self.marks(first))
        self.assertEqual(fake.shown("en-US", "IPHONE_M"), self.marks(first, "en", "medium"))
        self.assertEqual(fake.shown("ja", "IPHONE_L"), ["그대로"])

        self.assertIn("모두 같아요", self.go(fake, self.groups("abc"))[0])
        self.assertEqual(fake.writes, [])

        second = self.groups("aXc")
        self.go(fake, second)
        self.assertEqual(fake.shown("ko", "IPHONE_L"), self.marks(second))
        uploaded = [w for w in fake.writes if w == ("POST", "appAssetLibraryImages")]
        self.assertEqual(len(uploaded), 4)   # 두 언어, 두 크기에서 한 장씩

        self.go(fake, first)   # 되돌리면 라이브러리에 남은 그림을 다시 쓴다
        self.assertEqual(fake.shown("ko", "IPHONE_L"), self.marks(first))
        self.assertNotIn(("POST", "appAssetLibraryImages"), fake.writes)

    def test_order_only(self):
        fake, groups = Fake(), self.groups("abc")
        for (language, size), shots in groups.items():
            fake.hang({"ko": "ko", "en": "en-US"}[language], {"large": "IPHONE_L", "medium": "IPHONE_M"}[size],
                      [s["mark"] for s in reversed(shots)])
        self.go(fake, groups)
        self.assertEqual(fake.shown("ko", "IPHONE_L"), self.marks(groups))
        self.assertEqual({w[1] for w in fake.writes}, {"appAssetLibraryPlacementOrderingRequests"})

    def test_full_group(self):
        fake, groups = Fake(limit=3), self.groups("abc")
        fake.hang("ko", "IPHONE_L", [None, None, None])
        self.go(fake, groups)
        self.assertEqual(fake.shown("ko", "IPHONE_L"), self.marks(groups))

    def test_check_writes_nothing(self):
        fake = Fake()
        self.assertIn("올리지 않았어요", self.go(fake, self.groups("abc"), "check")[-1])
        self.assertEqual(fake.writes, [])

    def test_released_version_is_not_touched(self):
        fake = Fake(state="READY_FOR_DISTRIBUTION")
        with self.assertRaisesRegex(up.Stop, "새 버전이 없어요"):
            self.go(fake, self.groups("abc"))
        self.assertEqual(fake.writes, [])

    def test_refused_picture_keeps_the_current_ones(self):
        fake = Fake()
        fake.hang("ko", "IPHONE_L", ["지금"])
        fake.reject = "en-2-"
        with self.assertRaisesRegex(up.Stop, "받지 않았어요"):
            self.go(fake, self.groups("abc"))
        self.assertEqual(fake.shown("ko", "IPHONE_L"), ["지금"])
        self.assertNotIn("FAILED", [i["state"] for i in fake.images.values()])
        fake.reject = None
        self.go(fake, self.groups("abc"))   # 다시 돌리면 이어서 끝난다
        self.assertEqual(fake.shown("ko", "IPHONE_L"), self.marks(self.groups("abc")))

    def test_names(self):
        for pattern in ("{}_0_ABC.png", "{}.png_0_ABC.png", "{}.png"):
            self.assertEqual(self.groups("ab", name=pattern)[("ko", "large")][1]["label"], "ko-2-shot2-blue-large")
        with self.assertRaisesRegex(up.Stop, "빠져"):
            up.read_pictures(self.folder_without("ko-1-"), ["ko"])

    def folder_without(self, start):
        folder = tempfile.mkdtemp()
        items = [f"ko-{i}-s-blue-large.png" for i in (1, 2) if not f"ko-{i}-".startswith(start)]
        for item in items:
            with open(os.path.join(folder, item), "wb") as file:
                file.write(png("a", LARGE))
        with open(os.path.join(folder, "manifest.json"), "w") as file:
            json.dump([{"attachments": [{"exportedFileName": i, "suggestedHumanReadableName": i} for i in items]}], file)
        return folder

    def test_signature(self):
        body = "".join(self.key.splitlines()[1:-1])
        for text in (self.key, self.key.replace("\n", " "), self.key.replace("\n", "\\n"), body):
            head, claims, signature = up.Asc("KEY", "ISSUER", text).jwt().split(".")
            raw = base64.urlsafe_b64decode(signature + "==")
            self.assertEqual(len(raw), 64)
            number = lambda b: (lambda v: b"\x02" + bytes([len(v)]) + v)((b"\0" + b) if b[0] > 127 else b.lstrip(b"\0") or b"\0")
            whole = number(raw[:32]) + number(raw[32:])
            with tempfile.TemporaryDirectory() as folder:
                for name, data in (("key", self.key.encode()), ("sig", b"\x30" + bytes([len(whole)]) + whole)):
                    with open(os.path.join(folder, name), "wb") as file:
                        file.write(data)
                subprocess.run(["openssl", "pkey", "-in", folder + "/key", "-pubout", "-out", folder + "/pub"], check=True)
                done = subprocess.run(["openssl", "dgst", "-sha256", "-verify", folder + "/pub", "-signature", folder + "/sig"],
                                      input=f"{head}.{claims}".encode(), capture_output=True)
            self.assertEqual(done.returncode, 0, done)
        with self.assertRaisesRegex(up.Stop, "ASC_PRIVATE_KEY"):
            up.Asc("KEY", "ISSUER", "아무 글자").jwt()


if __name__ == "__main__":
    unittest.main()
