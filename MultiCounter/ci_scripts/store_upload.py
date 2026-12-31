#!/usr/bin/env python3
"""앱스토어 스크린샷 중 바뀐 것만 App Store Connect에 올린다. 앱마다 같은 파일이고, 앱별 값은 store_upload.json에 있다.

store_upload.json의 "mode"
  off    아무것도 하지 않는다. App Store Connect에 접속하지도 않는다.
  check  읽기만 하고, 무엇을 올릴지 로그에 적는다.
  on     바뀐 그림을 올리고 새 버전의 스크린샷을 바꾼다. 심사 제출은 하지 않는다.
"hold"에 이유가 적혀 있으면 mode가 on이어도 올리지 않는다.

바뀌었는지는 그림 파일의 SHA-256으로 본다. 올릴 때 그 값을 이미지의 referenceName에 적어 두고, 다음 실행에서
스토어에 걸린 순서와 비교한다. 순서와 값이 모두 같으면 쓰기 요청을 하나도 보내지 않는다.

키는 Xcode Cloud 워크플로의 환경 변수(Secret)로만 받는다: ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY(.p8 내용).
"""
import base64
import hashlib
import json
import os
import re
import struct
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

API = "https://api.appstoreconnect.apple.com"
TYPE = "APP_SCREENSHOT"
CATEGORY = "APP_SCREENSHOTS_AND_PREVIEWS"
EDITABLE = ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY")
# 이 상태의 이미지는 다시 쓰지 않고 새로 올린다
UNUSABLE = ("AWAITING_UPLOAD", "FAILED", "REJECTED", "ARCHIVED")
# StoreFrame.swift가 붙이는 이름: ko-1-pages-blue-large.png
NAME = re.compile(r"^(?P<lang>[a-z]{2}(?:-[A-Za-z]+)?)-(?P<order>\d+)-(?P<scene>.+)-(?P<size>large|medium)(?:\.png)?(?:_.*)?(?:\.png)?$")


class Stop(Exception):
    """사람이 봐야 하는 문제. 메시지를 로그에 남기고 빌드를 실패로 끝낸다."""


# MARK: - App Store Connect


class Asc:
    def __init__(self, key_id, issuer, private_key, base=API):
        self.key_id, self.issuer, self.base = key_id, issuer, base
        body = re.sub(r"-----[^-]+-----|\\n|\s", "", private_key)   # 줄바꿈이 사라진 채 붙여 넣어도 읽는다
        lines = "\n".join(body[i:i + 64] for i in range(0, len(body), 64))
        self.pem = f"-----BEGIN PRIVATE KEY-----\n{lines}\n-----END PRIVATE KEY-----\n"
        self.token, self.expires = None, 0

    def jwt(self):
        now = int(time.time())
        if self.token and now < self.expires - 120:
            return self.token
        encode = lambda data: base64.urlsafe_b64encode(data).rstrip(b"=")
        head = encode(json.dumps({"alg": "ES256", "kid": self.key_id, "typ": "JWT"}).encode())
        claims = encode(json.dumps(
            {"iss": self.issuer, "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"}).encode())
        with tempfile.NamedTemporaryFile("w", suffix=".pem") as file:   # 0600으로 만들어지고 바로 지워진다
            file.write(self.pem)
            file.flush()
            signed = subprocess.run(
                ["openssl", "dgst", "-sha256", "-sign", file.name], input=head + b"." + claims, capture_output=True)
        if signed.returncode:
            raise Stop("ASC_PRIVATE_KEY를 읽지 못했어요. .p8 파일 내용을 그대로 넣었는지 확인해 주세요.")
        self.token = (head + b"." + claims + b"." + encode(raw_signature(signed.stdout))).decode()
        self.expires = now + 900
        return self.token

    def call(self, method, path, query=None, body=None):
        url = path if path.startswith("http") else self.base + path
        if query:
            url += "?" + urllib.parse.urlencode(query)
        data = json.dumps(body).encode() if body is not None else None
        for attempt in range(5):
            request = urllib.request.Request(url, data=data, method=method)
            request.add_header("Authorization", "Bearer " + self.jwt())
            if data:
                request.add_header("Content-Type", "application/json")
            try:
                with urllib.request.urlopen(request, timeout=60) as response:
                    text = response.read()
                    return json.loads(text) if text else None
            except urllib.error.HTTPError as error:
                text = error.read().decode("utf-8", "replace")
                # 만들기(POST)는 서버 오류 뒤에 다시 보내면 두 개가 생길 수 있어 429만 다시 보낸다
                if attempt < 4 and (error.code == 429 or (error.code >= 500 and method != "POST")):
                    time.sleep(2 ** attempt)
                    continue
                raise Stop(f"App Store Connect {method} {urllib.parse.urlsplit(url).path} → {error.code}: {reasons(text)}")
            except urllib.error.URLError as error:
                if attempt < 4 and method != "POST":
                    time.sleep(2 ** attempt)
                    continue
                raise Stop(f"App Store Connect에 연결하지 못했어요: {error.reason}")

    def every(self, path, query=None):
        data, included = [], []
        page = self.call("GET", path, query)
        while page:
            data += page["data"]
            included += page.get("included", [])
            following = page.get("links", {}).get("next")
            page = self.call("GET", following) if following else None
        return data, included


def raw_signature(der):
    """openssl의 DER 서명을 JWT가 쓰는 r||s 64바이트로 바꾼다"""
    parts, at = [], 2
    for _ in range(2):
        length = der[at + 1]
        parts.append(der[at + 2:at + 2 + length].lstrip(b"\0").rjust(32, b"\0"))
        at += 2 + length
    return b"".join(parts)


def reasons(text):
    try:
        return "; ".join(f"{e.get('code')} {e.get('detail') or e.get('title')}" for e in json.loads(text)["errors"])
    except (ValueError, KeyError, TypeError):
        return text[:300]


# MARK: - 찍은 그림


def pictures(bundle, languages):
    """테스트 결과에서 그림을 꺼내 {(언어, 크기): [순서대로 그림]}으로 묶는다"""
    folder = tempfile.mkdtemp()
    subprocess.run(
        ["xcrun", "xcresulttool", "export", "attachments", "--path", bundle, "--output-path", folder],
        check=True, stdout=subprocess.DEVNULL)
    return read_pictures(folder, languages)


def read_pictures(folder, languages):
    with open(os.path.join(folder, "manifest.json"), encoding="utf-8") as file:
        manifest = json.load(file)
    groups = {}
    for test in manifest:
        for item in test.get("attachments", []):
            match = NAME.match(item.get("suggestedHumanReadableName") or "")
            if not match:
                continue
            path = os.path.join(folder, item["exportedFileName"])
            with open(path, "rb") as file:
                data = file.read()
            if data[:8] != b"\x89PNG\r\n\x1a\n":
                raise Stop(f"{match.group(0)}이 PNG가 아니에요.")
            digest = hashlib.sha256(data).hexdigest()[:20]
            label = f"{match['lang']}-{match['order']}-{match['scene']}-{match['size']}"
            groups.setdefault((match["lang"], match["size"]), {})[int(match["order"])] = {
                "label": label, "mark": f"{label} {digest}", "data": data, "pixels": struct.unpack(">II", data[16:24]),
            }
    sizes = {size for _, size in groups}
    if not groups:
        raise Stop("테스트 결과에 스토어 그림이 없어요.")
    result = {}
    for language in languages:
        for size in sorted(sizes):
            shots = groups.get((language, size), {})
            if not shots or sorted(shots) != list(range(1, len(shots) + 1)):
                raise Stop(f"{language} {size} 그림이 빠져 있어요: {sorted(shots)}")
            result[(language, size)] = [shots[order] for order in sorted(shots)]
    return result


# MARK: - 비교하고 올리기


def placement_group(catalog, pixels):
    """이 크기를 받는 iPhone 스크린샷 자리와 최대 장수를 Apple 목록에서 찾는다"""
    specs = {s["specId"] for s in catalog["imageSpecs"]
             if (s["dimensions"]["minWidth"], s["dimensions"]["minHeight"]) == tuple(pixels)}
    kind = next(t for t in catalog["placementTypes"] if t["placementTypeId"] == TYPE)
    found = [m["placementGroupId"] for m in kind["specMappings"]
             if specs & set(m["specs"]) and m["placementGroupId"].startswith("IPHONE_")]
    if len(found) != 1:
        raise Stop(f"{pixels[0]}x{pixels[1]} 그림이 들어갈 자리를 하나로 정하지 못했어요: {found}")
    feature = next(f for f in catalog["features"] if f["featureId"] == "APP_STORE_VERSIONS")
    policy = next(p for p in feature["placementPolicies"] if p["placementType"] == TYPE)
    limit = next((g["maxCount"] for g in policy["groupLimits"] if found[0] in g["groupIds"]), 10)
    return found[0], limit


def placed(asc, localization, group):
    """지금 걸려 있는 스크린샷을 보이는 순서대로: [(자리 id, 이미지 표시)]"""
    data, included = asc.every(f"/v1/appStoreVersionLocalizations/{localization}/placements", {
        "filter[placementType]": TYPE, "filter[placementGroup]": group,
        "sort": "placementGroupPosition", "include": "image", "limit": 50,
    })
    marks = {i["id"]: i["attributes"].get("referenceName") for i in included if i["type"] == "appAssetLibraryImages"}
    return [(p["id"], marks.get(((p["relationships"].get("image") or {}).get("data") or {}).get("id"))) for p in data]


def image_id(asc, library, shot, log):
    """같은 그림이 라이브러리에 있으면 그것을, 없으면 새로 올려서 id를 준다"""
    data, _ = asc.every(f"/v1/appAssetLibraries/{library}/images", {"filter[referenceName]": shot["mark"], "limit": 50})
    for image in data:
        attributes = image["attributes"]
        if attributes.get("referenceName") == shot["mark"] and attributes["state"] not in UNUSABLE:
            return finished(asc, image["id"], shot)
    image = asc.call("POST", "/v1/appAssetLibraryImages", body={"data": {
        "type": "appAssetLibraryImages",
        "attributes": {"fileName": shot["label"] + ".png", "fileSize": len(shot["data"]),
                       "category": CATEGORY, "referenceName": shot["mark"]},
        "relationships": {"assetLibrary": {"data": {"type": "appAssetLibraries", "id": library}}},
    }})["data"]
    try:
        for part in image["attributes"]["uploadOperations"]:
            send(part, shot["data"])
        asc.call("PATCH", f"/v1/appAssetLibraryImages/{image['id']}", body={"data": {
            "type": "appAssetLibraryImages", "id": image["id"], "attributes": {"uploaded": True}}})
        finished(asc, image["id"], shot)
    except Exception:
        try:   # 방금 만든 이미지만 치운다
            asc.call("DELETE", f"/v1/appAssetLibraryImages/{image['id']}")
        except Stop:
            pass
        raise
    log(f"  올림: {shot['label']}")
    return image["id"]


def send(part, data):
    """받은 주소로 파일 조각을 보낸다. 주소 자체가 권한이라 로그에 남기지 않는다"""
    chunk = data[part["offset"]:part["offset"] + part["length"]]
    for attempt in range(4):
        request = urllib.request.Request(part["url"], data=chunk, method=part["method"])
        for header in part.get("requestHeaders", []):
            request.add_header(header["name"], header["value"])
        try:
            with urllib.request.urlopen(request, timeout=120):
                return
        except urllib.error.URLError as error:
            if attempt == 3:
                raise Stop(f"그림을 보내지 못했어요: {getattr(error, 'code', '연결 오류')}")
            time.sleep(2 ** attempt)


def finished(asc, image, shot, wait=300):
    """Apple이 그림을 다 처리할 때까지 기다린다"""
    until = time.time() + wait
    while True:
        attributes = asc.call("GET", f"/v1/appAssetLibraryImages/{image}")["data"]["attributes"]
        if attributes["state"] in UNUSABLE:
            raise Stop(f"{shot['label']}을 Apple이 받지 않았어요: {attributes.get('stateDetails')}")
        if attributes["state"] != "UPLOAD_COMPLETE":
            return image
        if time.time() > until:
            raise Stop(f"{shot['label']} 처리가 {wait}초 안에 끝나지 않았어요.")
        time.sleep(3)


def replace(asc, change, images):
    """한 언어, 한 크기의 스크린샷을 새 그림으로 바꾸고 순서를 맞춘다. 같은 그림의 자리는 그대로 둔다"""
    wanted = [shot["mark"] for shot in change["shots"]]
    keep, stale = {}, []
    for placement, mark in change["now"]:
        if mark in wanted and mark not in keep:
            keep[mark] = placement
        else:
            stale.append(placement)
    room = change["limit"] - len(change["now"])
    for mark in wanted:
        if mark in keep:
            continue
        if room <= 0:   # 자리가 꽉 찼을 때만 먼저 하나 비운다
            asc.call("DELETE", f"/v1/appAssetLibraryPlacements/{stale.pop()}")
            room += 1
        keep[mark] = asc.call("POST", "/v1/appAssetLibraryPlacements", body={"data": {
            "type": "appAssetLibraryPlacements",
            "attributes": {"placementType": TYPE, "placementGroup": change["group"]},
            "relationships": {
                "image": {"data": {"type": "appAssetLibraryImages", "id": images[mark]}},
                "appStoreVersionLocalization": {
                    "data": {"type": "appStoreVersionLocalizations", "id": change["localization"]}},
            },
        }})["data"]["id"]
        room -= 1
    for placement in stale:
        asc.call("DELETE", f"/v1/appAssetLibraryPlacements/{placement}")
    asc.call("POST", "/v1/appAssetLibraryPlacementOrderingRequests", body={"data": {
        "type": "appAssetLibraryPlacementOrderingRequests",
        "attributes": {"placementGroup": change["group"]},
        "relationships": {
            "orderedPlacements": {"data": [{"type": "appAssetLibraryPlacements", "id": keep[m]} for m in wanted]},
            "appStoreVersionLocalization": {
                "data": {"type": "appStoreVersionLocalizations", "id": change["localization"]}},
        },
    }})
    if [mark for _, mark in placed(asc, change["localization"], change["group"])] != wanted:
        raise Stop(f"{change['name']}: 올린 뒤 순서가 달라요. App Store Connect에서 확인해 주세요.")


def compare(asc, config, groups):
    """스토어와 다른 묶음만 돌려준다"""
    versions, _ = asc.every(f"/v1/apps/{config['app']}/appStoreVersions", {"filter[platform]": "IOS", "limit": 20})
    if not versions:
        raise Stop("앱스토어 버전이 없어요.")
    state = lambda v: v["attributes"].get("appVersionState") or v["attributes"].get("appStoreState")
    editable = next((v for v in versions if state(v) in EDITABLE), None)
    version = editable or max(versions, key=lambda v: v["attributes"].get("createdDate") or "")
    rows, _ = asc.every(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations", {"limit": 50})
    localizations = {row["attributes"]["locale"]: row["id"] for row in rows}
    catalog = asc.call("GET", "/v1/appAssetLibraryRefData")["data"][0]["attributes"]

    changes = []
    for (language, size), shots in groups.items():
        locale = config["locales"][language]
        if locale not in localizations:
            raise Stop(f"앱스토어 버전 {version['attributes']['versionString']}에 {locale}가 없어요.")
        if len({shot["pixels"] for shot in shots}) != 1:
            raise Stop(f"{language} {size} 그림 크기가 서로 달라요.")
        group, limit = placement_group(catalog, shots[0]["pixels"])
        if len(shots) > limit:
            raise Stop(f"{language} {size}: {len(shots)}장인데 {limit}장까지만 걸 수 있어요.")
        now = placed(asc, localizations[locale], group)
        if [mark for _, mark in now] != [shot["mark"] for shot in shots]:
            changes.append({"name": f"{locale} {size}", "localization": localizations[locale],
                            "group": group, "limit": limit, "now": now, "shots": shots})
    return version["attributes"]["versionString"], editable is not None, changes


def run(config, groups, asc, log=print):
    version, editable, changes = compare(asc, config, groups)
    if not changes:
        log(f"버전 {version}의 스크린샷과 모두 같아요. 올리지 않았어요.")
        return
    for change in changes:
        have = {mark for _, mark in change["now"]}
        fresh = [shot["label"] for shot in change["shots"] if shot["mark"] not in have]
        log(f"바뀜: {change['name']} (지금 {len(change['now'])}장 → {len(change['shots'])}장): {', '.join(fresh) or '순서만'}")
    if config["mode"] != "on":
        log("확인만 하는 상태라 올리지 않았어요.")
        return
    if not editable:
        raise Stop(f"바뀐 스크린샷이 있는데 올릴 새 버전이 없어요 (지금 {version}은 이미 출시됨). App Store Connect에서 새 버전을 만든 뒤 다시 돌려 주세요.")
    # 새 그림을 전부 올린 뒤에야 걸려 있는 것을 건드린다. 중간에 실패해도 지금 스크린샷이 남는다
    library = asc.call("GET", f"/v1/apps/{config['app']}/assetLibrary")["data"]["id"]
    images = {}
    for change in changes:
        have = {mark for _, mark in change["now"]}
        for shot in change["shots"]:
            if shot["mark"] not in have and shot["mark"] not in images:
                images[shot["mark"]] = image_id(asc, library, shot, log)
    for change in changes:
        replace(asc, change, images)
        log(f"바꿈: {change['name']}")
    log(f"버전 {version}의 스크린샷을 바꿨어요. 심사 제출은 하지 않았어요.")


def main(bundle):
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "store_upload.json"), encoding="utf-8") as file:
        config = json.load(file)
    if config["mode"] not in ("off", "check", "on"):
        raise Stop(f"store_upload.json의 mode를 모르겠어요: {config['mode']}")
    if config["mode"] == "off":
        print("스토어 업로드가 꺼져 있어요 (store_upload.json의 mode).")
        return
    if config["mode"] == "on" and config.get("hold"):
        raise Stop(f"올리지 않게 잠겨 있어요: {config['hold']}")
    keys = [os.environ.get(name, "").strip() for name in ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_PRIVATE_KEY")]
    if not all(keys):
        raise Stop("워크플로 환경 변수 ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY가 필요해요.")
    run(config, pictures(bundle, list(config["locales"])), Asc(*keys))


if __name__ == "__main__":
    try:
        main(sys.argv[1])
    except Stop as problem:
        print(f"스토어 업로드 실패: {problem}")
        sys.exit(1)
