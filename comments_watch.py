#!/usr/bin/env python3
"""Новые комментарии на YouTube, Rutube и в Инстаграме -> сообщение в Телеграм-бот.

Работает отдельно от monitor.py: только sendMessage, без getUpdates,
свой файл состояния. Поэтому зависшее решение в monitor.py её не задерживает.
Из окружения: TELEGRAM_TOKEN, CHAT_ID. YouTube читается сервисным аккаунтом
Google (GOOGLE_SA_FILE), только запросами GET.
Ключ Инстаграма лежит в файле IG_TOKEN_FILE и раз в неделю продлевается сам.
"""
import base64
import fcntl
import html
import json
import os
import subprocess
import sys
import tempfile
import time

import requests

BASE = os.environ.get('COMMENTS_DIR', '/opt/comments')
STATE = os.path.join(BASE, 'state.json')
GOOGLE_SA_FILE = os.environ.get('GOOGLE_SA_FILE', '/etc/sitestats/google-sa.json')
YT_CHANNEL = os.environ.get('YOUTUBE_CHANNEL_ID', 'UCJf9T-sZh_rYmAJoL2oz5uw')
RT_CHANNEL = os.environ.get('RUTUBE_CHANNEL_ID', '25186757')
IG_TOKEN_FILE = os.environ.get('IG_TOKEN_FILE', os.path.join(BASE, 'instagram-token'))
IG = 'https://graph.instagram.com'
IG_REFRESH_DAYS = 7  # ключ живёт 60 дней
HEADERS = {'User-Agent': 'comments-notifier/1.0'}


class Partial(Exception):
    """Часть роликов не ответила; items — то, что удалось прочитать."""
    def __init__(self, items):
        super().__init__('ответили не все ролики')
        self.items = items


def get(url, bearer=None, **params):
    headers = dict(HEADERS)
    if bearer:
        headers['Authorization'] = f'Bearer {bearer}'
    r = requests.get(url, params=params, headers=headers, timeout=20)
    if r.status_code != 200:
        # Без адреса запроса: в нём ключ.
        raise RuntimeError(f'HTTP {r.status_code}')
    return r.json()


def b64u(b):
    return base64.urlsafe_b64encode(b).rstrip(b'=').decode()


def google_token():
    """Токен сервисного аккаунта на час. Подпись через openssl, без библиотек."""
    with open(GOOGLE_SA_FILE, encoding='utf-8') as f:
        sa = json.load(f)
    now = int(time.time())
    head = b64u(json.dumps({'alg': 'RS256', 'typ': 'JWT'}).encode())
    # commentThreads не принимает youtube.readonly, нужна именно эта область
    claim = b64u(json.dumps({
        'iss': sa['client_email'], 'aud': 'https://oauth2.googleapis.com/token',
        'scope': 'https://www.googleapis.com/auth/youtube.force-ssl',
        'iat': now, 'exp': now + 3600}).encode())
    unsigned = f'{head}.{claim}'
    fd, keyfile = tempfile.mkstemp(dir='/run' if os.access('/run', os.W_OK) else None)
    try:
        with os.fdopen(fd, 'w') as f:
            f.write(sa['private_key'])
        sig = subprocess.run(['openssl', 'dgst', '-sha256', '-sign', keyfile],
                             input=unsigned.encode(), stdout=subprocess.PIPE,
                             check=True).stdout
    finally:
        os.unlink(keyfile)
    r = requests.post('https://oauth2.googleapis.com/token', timeout=20, data={
        'grant_type': 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        'assertion': f'{unsigned}.{b64u(sig)}'})
    if r.status_code != 200:
        raise RuntimeError(f'вход Google: HTTP {r.status_code}')
    return r.json()['access_token']


def youtube():
    """Последние 100 веток канала и ответы в них (API отдаёт до 5 на ветку)."""
    data = get('https://www.googleapis.com/youtube/v3/commentThreads',
               part='snippet,replies', maxResults=100, textFormat='plainText',
               allThreadsRelatedToChannelId=YT_CHANNEL,
               bearer=google_token())
    out = []
    for t in data.get('items', []):
        for c in [t['snippet']['topLevelComment']] + t.get('replies', {}).get('comments', []):
            s = c['snippet']
            if s.get('authorChannelId', {}).get('value') == YT_CHANNEL:
                continue  # собственные ответы
            vid = t['snippet'].get('videoId', '')
            out.append({'id': c['id'], 'author': s.get('authorDisplayName', ''),
                        'text': s.get('textDisplay', ''),
                        'url': f"https://www.youtube.com/watch?v={vid}&lc={c['id']}"})
    return out


def rutube():
    """Комментарии к 10 последним роликам. Формат неофициальный.

    Rutube временами отказывает программам (HTTP 403), поэтому запросов мало,
    между ними пауза, а отказ по одному ролику не отменяет остальные."""
    videos = get(f'https://rutube.ru/api/video/person/{RT_CHANNEL}/')['results'][:10]
    out, failed = [], 0
    for v in videos:
        time.sleep(3)
        try:
            data = get(f"https://rutube.ru/api/v3/comments/video/{v['id']}/",
                       client='wdp', sort_by='date_added_desc', limit=20)
        except (RuntimeError, requests.RequestException):
            failed += 1
            continue
        for c in data['results']:
            user = c.get('user') or {}
            if str(user.get('id')) == RT_CHANNEL:
                continue
            out.append({'id': str(c['id']), 'author': user.get('name', ''),
                        'text': c.get('text', ''),
                        'url': f"https://rutube.ru/video/{v['id']}/"})
    if failed and failed == len(videos):
        raise RuntimeError('ни один ролик не ответил')
    if failed:
        raise Partial(out)
    return out


def instagram_token():
    """Читает ключ и продлевает его, если файл старше недели."""
    with open(IG_TOKEN_FILE, encoding='utf-8') as f:
        token = f.read().strip()
    if time.time() - os.path.getmtime(IG_TOKEN_FILE) > IG_REFRESH_DAYS * 86400:
        try:
            new = get(f'{IG}/refresh_access_token',
                      grant_type='ig_refresh_token', access_token=token)['access_token']
        except Exception as e:
            print(f'Инстаграм: ключ не продлён ({type(e).__name__}), повторю')
        else:
            tmp = IG_TOKEN_FILE + '.tmp'
            fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
            with os.fdopen(fd, 'w', encoding='utf-8') as f:
                f.write(new)
            os.replace(tmp, IG_TOKEN_FILE)
            token = new
            print('Инстаграм: ключ продлён')
    return token


def instagram():
    """Комментарии и ответы к 25 последним публикациям."""
    token = instagram_token()
    me = get(f'{IG}/me', fields='username', access_token=token)['username']
    media = get(f'{IG}/me/media', fields='id,permalink,comments_count',
                limit=25, access_token=token)
    out = []
    for m in media.get('data', []):
        if not m.get('comments_count'):
            continue
        data = get(f"{IG}/{m['id']}/comments", limit=50, access_token=token,
                   fields='id,text,username,replies{id,text,username}')
        for c in data.get('data', []):
            for x in [c] + c.get('replies', {}).get('data', []):
                if x.get('username') == me:
                    continue
                out.append({'id': x['id'], 'author': x.get('username', ''),
                            'text': x.get('text', ''), 'url': m['permalink']})
    return out


def send(text):
    try:
        r = requests.post(
            f"https://api.telegram.org/bot{os.environ['TELEGRAM_TOKEN']}/sendMessage",
            data={'chat_id': os.environ['CHAT_ID'], 'text': text,
                  'parse_mode': 'HTML', 'disable_web_page_preview': True},
            timeout=20)
        return r.status_code == 200
    except requests.RequestException:
        return False


def message(name, c):
    text = c['text'][:1500] or '(без текста)'
    return (f"💬 <b>{name}</b>: новый комментарий\n"
            f"{html.escape(c['author'] or 'Без имени')}: {html.escape(text)}\n{c['url']}")


def save(state):
    tmp = STATE + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        json.dump(state, f, ensure_ascii=False)
    os.replace(tmp, STATE)


def check(name, fetch, state, every_min=10, warn_hours=3):
    st = state.setdefault(name, {'seen': None})
    now = time.time()
    if now - st.get('last', 0) < every_min * 60 - 60:
        return
    st['last'] = now
    try:
        try:
            items = fetch()
        except Partial as e:
            if st['seen'] is None:
                raise RuntimeError(str(e))  # для первого запоминания нужны все
            items = e.items
    except Exception as e:
        # Текст сетевых ошибок содержит адрес с ключом, поэтому пишем только тип.
        reason = str(e) if type(e) is RuntimeError else type(e).__name__
        since = st.setdefault('fail_since', now)
        print(f'{name}: ошибка {reason}')
        if now - since >= warn_hours * 3600 and not st.get('warned'):
            st['warned'] = send(f'⚠️ {name}: комментарии не проверяются уже '
                                f'{warn_hours} ч ({html.escape(reason)}).')
        return
    st.pop('fail_since', None)
    if st.pop('warned', None):
        send(f'✅ {name}: комментарии снова проверяются.')
    if st['seen'] is None:  # первый запуск: старые комментарии не присылаем
        st['seen'] = [c['id'] for c in items]
        print(f'{name}: запомнил {len(items)} старых')
        return
    known = set(st['seen'])
    for c in reversed(items):
        if c['id'] in known:
            continue
        if not send(message(name, c)):
            print(f'{name}: Телеграм не принял, повторю в следующий раз')
            break
        known.add(c['id'])
        st['seen'] = (st['seen'] + [c['id']])[-5000:]
        save(state)


def main():
    os.makedirs(BASE, exist_ok=True)
    lock = open(os.path.join(BASE, 'lock'), 'w')
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        sys.exit(0)
    state = {}
    if os.path.exists(STATE):
        with open(STATE, encoding='utf-8') as f:
            state = json.load(f)
    if os.path.exists(GOOGLE_SA_FILE):
        check('YouTube', youtube, state)
    check('Rutube', rutube, state, every_min=30, warn_hours=24)
    if os.path.exists(IG_TOKEN_FILE):
        check('Инстаграм', instagram, state)
    save(state)


if __name__ == '__main__':
    main()
