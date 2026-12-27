#!/usr/bin/env python3
"""Ставит подготовленные обложки на Shorts канала сразу после выхода.

Ролик узнаёт по строке описания «...успешный успех», серия N. Картинка: covers/N.png.
Каждую серию обрабатывает один раз (state.json). Кроме обложки ничего не меняет.
Режимы: без параметров (cron), --check (показать, что видно, ничего не менять).
"""
import json, os, re, sys, time, urllib.error, urllib.parse, urllib.request

BASE = os.environ.get("YTC_BASE", "/opt/ytcovers")
API = os.environ.get("YTC_API", "https://www.googleapis.com")
TOKEN_URL = os.environ.get("YTC_TOKEN_URL", "https://oauth2.googleapis.com/token")
TG_ENV = os.environ.get("YTC_TG_ENV", "/opt/monitor/.env")
TG_API = os.environ.get("YTC_TG_API", "https://api.telegram.org")
SERIES = re.compile(r"успешный успех[»\"]?,\s*серия\s+(\d+)\b", re.I)
WARN_AFTER = 6  # неудач подряд, прежде чем писать в Телеграм


def path(name):
    return os.path.join(BASE, name)


def log(msg):
    print(time.strftime("%Y-%m-%d %H:%M:%S"), msg, flush=True)


def load(name, default):
    try:
        with open(path(name), encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        return default


def save_state(state):
    tmp = path("state.json.tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(state, f, ensure_ascii=False, indent=1)
    os.replace(tmp, path("state.json"))


def request(url, data=None, headers=None):
    req = urllib.request.Request(url, data=data, headers=headers or {})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        # тело ответа Google не содержит ключей, но на всякий случай режем
        raise RuntimeError("HTTP %s: %s" % (e.code, e.read().decode("utf-8", "replace")[:300]))


def access_token():
    t = load("token.json", None)
    if not t:
        return None
    body = urllib.parse.urlencode({
        "client_id": t["client_id"], "client_secret": t["client_secret"],
        "refresh_token": t["refresh_token"], "grant_type": "refresh_token"}).encode()
    return request(TOKEN_URL, body)["access_token"]


def get(token, method, **params):
    return request("%s/youtube/v3/%s?%s" % (API, method, urllib.parse.urlencode(params)),
                   headers={"Authorization": "Bearer " + token})


def recent(token):
    ch = get(token, "channels", part="contentDetails,snippet", mine="true")["items"][0]
    up = ch["contentDetails"]["relatedPlaylists"]["uploads"]
    items = get(token, "playlistItems", part="snippet", playlistId=up, maxResults=15).get("items", [])
    out = []
    for i in items:
        m = SERIES.search(i["snippet"].get("description", ""))
        if m:
            out.append((int(m.group(1)), i["snippet"]["resourceId"]["videoId"], i["snippet"]["title"]))
    return ch["snippet"]["title"], out


def ready(token, vid):
    v = get(token, "videos", part="processingDetails,status", id=vid)["items"][0]
    return v.get("processingDetails", {}).get("processingStatus") == "succeeded"


def set_cover(token, vid, file):
    with open(file, "rb") as f:
        img = f.read()
    return request("%s/upload/youtube/v3/thumbnails/set?%s" % (API, urllib.parse.urlencode(
        {"videoId": vid, "uploadType": "media"})), img,
        {"Authorization": "Bearer " + token, "Content-Type": "image/png"})


def telegram(text):
    env = {}
    try:
        with open(TG_ENV, encoding="utf-8") as f:
            for line in f:
                if "=" in line and not line.lstrip().startswith("#"):
                    k, v = line.strip().split("=", 1)
                    env[k.strip().removeprefix("export ").strip()] = v.strip().strip("'\"")
    except OSError:
        return False
    names = load("telegram.json", {"token": "TELEGRAM_BOT_TOKEN", "chat": "TELEGRAM_CHAT_ID"})
    if not env.get(names["token"]) or not env.get(names["chat"]):
        log("телеграм: не нашёл токен или чат")
        return False
    try:
        request("%s/bot%s/sendMessage" % (TG_API, env[names["token"]]),
                urllib.parse.urlencode({"chat_id": env[names["chat"]], "text": text}).encode())
        return True
    except Exception as e:
        log("телеграм: не отправилось (%s)" % type(e).__name__)
        return False


def covers():
    d = path("covers")
    return {int(f[:-4]) for f in os.listdir(d) if re.fullmatch(r"\d+\.png", f)}


def run():
    state = load("state.json", {"done": {}, "fails": 0, "warned": False})
    todo = covers() - {int(n) for n in state["done"]}
    if not todo or not os.path.exists(path("token.json")):
        return 0
    try:
        token = access_token()
        _, videos = recent(token)
        for n, vid, title in videos:
            if n not in todo:
                continue
            if not ready(token, vid):
                log("серия %d: YouTube ещё обрабатывает ролик" % n)
                continue
            set_cover(token, vid, path("covers/%d.png" % n))
            state["done"][str(n)] = {"video": vid, "at": time.strftime("%Y-%m-%d %H:%M:%S")}
            save_state(state)
            log("серия %d: обложка поставлена, %s" % (n, vid))
        if state["fails"] or state["warned"]:
            state.update(fails=0, warned=False)
            save_state(state)
        return 0
    except Exception as e:
        state["fails"] += 1
        log("ошибка %d: %s" % (state["fails"], e))
        if state["fails"] >= WARN_AFTER and not state["warned"]:
            state["warned"] = telegram("Не могу поставить обложку на YouTube, пробую дальше. Причина: %s" % str(e)[:200])
        save_state(state)
        return 1


def check():
    token = access_token()
    if not token:
        print("доступа Google ещё нет")
        return 1
    name, videos = recent(token)
    done = load("state.json", {"done": {}})["done"]
    print("канал:", name)
    print("обложки в папке:", sorted(covers()))
    for n, vid, title in videos:
        print("серия %d, %s, обработан: %s, %s" % (
            n, vid, ready(token, vid), "готово раньше" if str(n) in done else "ждёт обложку"))
    return 0


if __name__ == "__main__":
    sys.exit(check() if "--check" in sys.argv else run())
