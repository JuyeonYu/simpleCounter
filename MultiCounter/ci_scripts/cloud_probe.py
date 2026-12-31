"""Temporary: checks store_upload.py on the Xcode Cloud Mac with a fake App Store Connect. Not merged."""
import json, os, subprocess, sys, unittest
import store_upload as up
import test_store_upload as t
bundle, good = sys.argv[1], int(sys.argv[2])
code = 1
try:
    os.environ["no_proxy"] = "127.0.0.1"
    config = json.load(open("store_upload.json"))
    print("python", sys.version)
    groups = up.pictures(bundle, list(config["locales"]))
    for key, shots in groups.items():
        print(key, [(s["mark"], s["pixels"], len(s["data"])) for s in shots])
    assert len(groups) == 2 * len(config["locales"]), groups.keys()
    assert all(len(s) >= 4 for s in groups.values())
    assert {s["pixels"] for (l, z), g in groups.items() for s in g} == {(1320, 2868), (1206, 2622)}
    print("unit tests")
    result = unittest.TextTestRunner().run(unittest.defaultTestLoader.loadTestsFromModule(t))
    assert result.wasSuccessful() and result.testsRun == 8
    pem = subprocess.run(["openssl", "genpkey", "-algorithm", "EC", "-pkeyopt", "ec_paramgen_curve:P-256"], capture_output=True, text=True, check=True).stdout
    fake = t.Fake()
    asc = up.Asc("K", "I", pem, fake.base)
    c = {"mode": "on", "app": "1", "locales": config["locales"]}
    up.run(c, groups, asc); assert fake.writes
    fake.writes.clear(); up.run(c, groups, asc); assert fake.writes == []
    # The real server must be reachable and must refuse a made-up key; nothing can be read or written with it.
    try:
        up.Asc("AAAAAAAAAA", "00000000-0000-0000-0000-000000000000", pem).call("GET", "/v1/apps")
        raise AssertionError("made-up key accepted")
    except up.Stop as refused:
        print(refused); assert "401" in str(refused), refused
    code = good
except BaseException as e:
    import traceback; traceback.print_exc()
sys.exit(code)
