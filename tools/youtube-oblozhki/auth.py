#!/usr/bin/env python3
"""Разовое подключение доступа Google. Слушает только localhost сервера.

Пользователь открывает http://localhost:8765 через туннель ssh, выбирает файл
клиента (JSON из Google Cloud) и подтверждает доступ. Ключ пишется в token.json (600).
"""
import base64, hashlib, html, http.server, json, os, secrets, sys, urllib.parse, urllib.request

BASE = os.environ.get("YTC_BASE", "/opt/ytcovers")
AUTH = os.environ.get("YTC_AUTH_URL", "https://accounts.google.com/o/oauth2/v2/auth")
TOKEN_URL = os.environ.get("YTC_TOKEN_URL", "https://oauth2.googleapis.com/token")
API = os.environ.get("YTC_API", "https://www.googleapis.com")
PORT = int(os.environ.get("YTC_PORT", "8765"))
REDIRECT = "http://localhost:%d/gotovo" % PORT
SCOPES = ["https://www.googleapis.com/auth/youtube.upload", "https://www.googleapis.com/auth/youtube.readonly"]
STATE = secrets.token_urlsafe(24)
CSRF = secrets.token_urlsafe(24)
VERIFIER = secrets.token_urlsafe(48)
client = {}
finished = False

PAGE = """<!doctype html><html lang=ru><meta charset=utf-8><title>Обложки YouTube</title>
<style>body{font:18px/1.5 system-ui,sans-serif;max-width:620px;margin:60px auto;padding:0 20px;color:#1c1c1c}
button{font:inherit;padding:10px 22px;border:0;border-radius:8px;background:#ff5a00;color:#fff;cursor:pointer}
input{font:inherit;margin:14px 0;display:block}</style>%s</html>"""
FORM = """<h1>Обложки YouTube</h1><p>Выберите файл, который скачали из Google Cloud. Его имя начинается с client_secret.</p>
<input type=file id=f accept=.json><button id=b>Дальше, к Google</button><p id=m></p>
<script>b.onclick=async()=>{if(!f.files[0]){m.textContent='Сначала выберите файл.';return}
const r=await fetch('/klient',{method:'POST',headers:{'X-Key':'%s'},body:await f.files[0].text()});
const t=await r.text();if(r.ok)location.href=t;else m.textContent=t}</script>""" % CSRF


class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def out(self, body, code=200, raw=False):
        b = (body if raw else PAGE % body).encode()
        self.send_response(code)
        self.send_header("Content-Type", ("text/plain" if raw else "text/html") + "; charset=utf-8")
        self.send_header("Content-Length", str(len(b)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(b)

    def host_ok(self):
        return self.headers.get("Host") == "localhost:%d" % PORT

    def do_POST(self):
        if not self.host_ok() or self.path != "/klient" or self.headers.get("X-Key") != CSRF:
            return self.out("нет", 403, True)
        try:
            n = int(self.headers.get("Content-Length", 0))
            c = json.loads(self.rfile.read(min(n, 20000)))["installed"]
            client.update(id=c["client_id"], secret=c["client_secret"])
        except Exception:
            return self.out("Это не тот файл. Нужен клиент типа «Компьютерное приложение» (Desktop app).", 400, True)
        ch = base64.urlsafe_b64encode(hashlib.sha256(VERIFIER.encode()).digest()).rstrip(b"=").decode()
        self.out(AUTH + "?" + urllib.parse.urlencode({
            "client_id": client["id"], "redirect_uri": REDIRECT, "response_type": "code",
            "scope": " ".join(SCOPES), "access_type": "offline", "prompt": "consent",
            "state": STATE, "code_challenge": ch, "code_challenge_method": "S256"}), raw=True)

    def do_GET(self):
        global finished
        if not self.host_ok():
            return self.out("нет", 403, True)
        u = urllib.parse.urlparse(self.path)
        if u.path == "/":
            return self.out(FORM)
        if u.path != "/gotovo":
            return self.out("нет", 404, True)
        q = dict(urllib.parse.parse_qsl(u.query))
        if q.get("state") != STATE or not client:
            return self.out("<h1>Не получилось</h1><p>Начните заново: <a href='/'>первая страница</a>.</p>", 400)
        if "code" not in q:
            return self.out("<h1>Доступ не выдан</h1><p>Google ответил: %s. <a href='/'>Попробовать ещё раз</a>.</p>"
                            % html.escape(q.get("error", "неизвестно")), 400)
        try:
            t = self.call(TOKEN_URL, {"code": q["code"], "client_id": client["id"], "client_secret": client["secret"],
                                      "redirect_uri": REDIRECT, "grant_type": "authorization_code", "code_verifier": VERIFIER})
            miss = [s for s in SCOPES if s not in t.get("scope", "").split()]
            if miss or "refresh_token" not in t:
                return self.out("<h1>Не хватает галочек</h1><p>На странице Google отметьте оба разрешения. <a href='/'>Ещё раз</a>.</p>", 400)
            req = urllib.request.Request(API + "/youtube/v3/channels?part=snippet&mine=true",
                                         headers={"Authorization": "Bearer " + t["access_token"]})
            items = json.load(urllib.request.urlopen(req, timeout=60)).get("items")
            if not items:
                return self.out("<h1>Канала нет</h1><p>У этого аккаунта нет канала YouTube. <a href='/'>Ещё раз</a>, с другим аккаунтом.</p>", 400)
            tmp = os.path.join(BASE, "token.json.tmp")
            with os.fdopen(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
                json.dump({"client_id": client["id"], "client_secret": client["secret"], "refresh_token": t["refresh_token"]}, f)
            os.replace(tmp, os.path.join(BASE, "token.json"))
        except Exception as e:
            print("Ошибка:", type(e).__name__, flush=True)
            return self.out("<h1>Не получилось</h1><p>Google не принял запрос. <a href='/'>Попробовать ещё раз</a>.</p>", 502)
        name = items[0]["snippet"]["title"]
        finished = True
        self.out("<h1>Готово</h1><p>Подключён канал «%s». Эту вкладку и чёрное окно можно закрыть.</p>" % html.escape(name))
        print("Готово, канал подключён:", name, flush=True)

    @staticmethod
    def call(url, data):
        return json.load(urllib.request.urlopen(url, urllib.parse.urlencode(data).encode(), timeout=60))


if __name__ == "__main__":
    srv = http.server.HTTPServer(("127.0.0.1", PORT), H)
    print("Откройте в браузере http://localhost:%d" % PORT, flush=True)
    while not finished:
        srv.handle_request()
