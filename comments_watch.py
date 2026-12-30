#!/usr/bin/env python3
"""Новые комментарии и реакции -> сообщение в Телеграм-бот.

YouTube, Rutube, vc.ru, TenChat, Инстаграм.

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
import re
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
VC_PROFILE = os.environ.get('VC_PROFILE_ID', '6234395')
TENCHAT_USER = os.environ.get('TENCHAT_USERNAME', '')
PAGE_PAUSE = 3             # секунд между страницами одного сайта
MAX_OLD_PAGES = 10         # статей, ушедших с первой страницы профиля
REACTIONS_EVERY_HOURS = 3  # о реакциях к одной статье не чаще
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


def get_page(url):
    r = requests.get(url, headers=HEADERS, timeout=20)
    if r.status_code != 200:
        raise RuntimeError(f'HTTP {r.status_code}')
    r.encoding = 'utf-8'
    return r.text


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


# ── Статьи: vc.ru и TenChat ─────────────────────────────────
# Обычные страницы сайтов. API vc.ru закрыт для программ в robots.txt.
# Статья: {'id', 'url', 'title', 'comments', 'reactions'}

def vc_post(d):
    return {'id': str(d['id']), 'url': d['url'], 'title': d.get('title') or 'без названия',
            'comments': d['counters']['comments'],
            # counters.reactions на vc.ru всегда 0, считаем по видам реакций
            'reactions': sum(c['count'] for c in (d.get('reactions') or {}).get('counters', []))}


def vc_state(url):
    page = get_page(url)
    start = page.find('window.__INITIAL_STATE__')
    if start < 0:
        raise RuntimeError('страница изменилась')
    return json.JSONDecoder().raw_decode(page, page.index('{', start))[0]


def vc_posts():
    feed = vc_state(f'https://vc.ru/id{VC_PROFILE}').get('feed@subsite')
    if feed is None:
        raise RuntimeError('страница изменилась')
    return [vc_post(i['data']) for i in feed.get('items') or []
            if i.get('type') == 'entry'
            and str(i['data'].get('author', {}).get('id')) == VC_PROFILE]


def vc_one(post):
    return vc_post(vc_state(post['url'])[f"entry@{post['id']}"])


def tenchat_data(url):
    """Массив __NUXT_DATA__: числа внутри объектов — номера элементов в нём же."""
    m = re.search(r'<script[^>]*id="__NUXT_DATA__"[^>]*>(.*?)</script>', get_page(url), re.S)
    if not m:
        raise RuntimeError('страница изменилась')
    return json.loads(m.group(1))


def field(data, obj, key):
    i = obj.get(key)
    return data[i] if isinstance(i, int) and 0 <= i < len(data) else None


def tenchat_parse(data):
    posts = []
    for x in data:
        if not (isinstance(x, dict) and 'userCommentCount' in x and 'titleTransliteration' in x):
            continue
        user = field(data, x, 'user') or {}
        if field(data, user, 'username') != TENCHAT_USER:
            continue
        posts.append({'id': str(field(data, x, 'id')),
                      'url': f"https://tenchat.ru/media/{field(data, x, 'titleTransliteration')}",
                      'title': field(data, x, 'title') or 'без названия',
                      'comments': field(data, x, 'userCommentCount') or 0,
                      'reactions': field(data, x, 'reactionCount') or 0})
    return posts


def tenchat_posts():
    return tenchat_parse(tenchat_data(f'https://tenchat.ru/{TENCHAT_USER}'))


def tenchat_one(post):
    for p in tenchat_parse(tenchat_data(post['url'])):
        if p['id'] == post['id']:
            return p
    raise RuntimeError('страница изменилась')


def tenchat_comments(post):
    """Комментарии, видимые на странице статьи. Длинные ветки сайт обрезает."""
    time.sleep(PAGE_PAUSE)
    data = tenchat_data(post['url'])
    out = []
    for x in data:
        if not (isinstance(x, dict) and {'postId', 'rootId', 'text', 'status'} <= set(x)):
            continue
        if str(field(data, x, 'postId')) != post['id'] \
                or field(data, x, 'status') not in ('PUBLISHED', 'UPDATED'):
            continue
        user = field(data, x, 'user') or {}
        out.append({'id': str(field(data, x, 'id')),
                    'own': field(data, user, 'username') == TENCHAT_USER,
                    'author': field(data, user, 'displayName') or '',
                    'text': field(data, x, 'text') or '', 'url': post['url']})
    return out


def with_old_posts(fetch_posts, fetch_one, known):
    """Статьи из профиля плюс те, что уже ушли с его первой страницы."""
    posts = fetch_posts()
    ids = {p['id'] for p in posts}
    for p in [p for p in known.values() if p['id'] not in ids][-MAX_OLD_PAGES:]:
        time.sleep(PAGE_PAUSE)
        try:
            posts.append(fetch_one(p))
        except (RuntimeError, KeyError, ValueError, requests.RequestException):
            continue  # удалена или временный отказ, прежние числа остаются
    return posts


def attempt(name, st, fetch, every_min, warn_hours):
    """Запускает fetch не чаще every_min. Возвращает None, если рано или сбой."""
    now = time.time()
    if now - st.get('last', 0) < every_min * 60 - 60:
        return None
    st['last'] = now
    try:
        items = fetch()
    except Exception as e:
        # Текст сетевых ошибок содержит адрес с ключом, поэтому пишем только тип.
        reason = str(e) if type(e) is RuntimeError else type(e).__name__
        since = st.setdefault('fail_since', now)
        print(f'{name}: ошибка {reason}')
        if now - since >= warn_hours * 3600 and not st.get('warned'):
            st['warned'] = send(f'⚠️ {name}: комментарии не проверяются уже '
                                f'{warn_hours} ч ({html.escape(reason)}).')
        return None
    st.pop('fail_since', None)
    if st.pop('warned', None):
        send(f'✅ {name}: комментарии снова проверяются.')
    return items


def check(name, fetch, state, every_min=10, warn_hours=3):
    st = state.setdefault(name, {'seen': None})

    def full():
        try:
            return fetch()
        except Partial as e:
            if st['seen'] is None:  # для первого запоминания нужны все
                raise RuntimeError(str(e))
            return e.items

    items = attempt(name, st, full, every_min, warn_hours)
    if items is None:
        return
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


def send_comments(name, st, p, rec, comments, state):
    """Присылает новые комментарии статьи и двигает rec['comments'] по мере
    отправки. Что не ушло, повторится в следующий раз."""
    grown = p['comments'] - rec['comments']
    link = f"«{html.escape(p['title'])}»\n{p['url']}"
    if comments is None:  # vc.ru текстов без входа не показывает
        if send(f"💬 <b>{name}</b>: новых комментариев: {grown}, всего {p['comments']} "
                f"(ваши ответы тоже считаются)\n{link}#comments"):
            rec['comments'] = p['comments']
        return
    try:
        found = comments(p)
    except Exception as e:
        print(f'{name}: комментарии не прочитаны ({type(e).__name__}), повторю')
        return
    seen = st.setdefault('seen', [])
    fresh = sorted((c for c in found if c['id'] not in seen), key=lambda c: int(c['id']))
    # Больше, чем прирост, — это старые, которых бот ещё не видел: не присылаем
    old, fresh = fresh[:-grown], fresh[-grown:]
    seen.extend(c['id'] for c in old)
    for c in fresh:
        if not c['own'] and not send(message(name, c)):
            return
        seen.append(c['id'])
        del seen[:-5000]
        rec['comments'] += 1
        save(state)
    hidden = p['comments'] - rec['comments']
    if hidden <= 0 or send(
            f"💬 <b>{name}</b>: ещё новых комментариев: {hidden}. Они в свёрнутой ветке, "
            f"текст виден только на сайте (ваши ответы тоже считаются)\n{link}"):
        rec['comments'] = p['comments']


def check_articles(name, fetch_posts, fetch_one, comments, state, every_min=30, warn_hours=24):
    st = state.setdefault(name, {'posts': None})
    known = st['posts'] or {}

    def fetch():
        posts = with_old_posts(fetch_posts, fetch_one, known)
        if st['posts'] is None and comments:
            st['seen'] = [c['id'] for p in posts if p['comments'] for c in comments(p)]
        return posts

    posts = attempt(name, st, fetch, every_min, warn_hours)
    if posts is None:
        return
    if st['posts'] is None:  # первый запуск: прежние комментарии не присылаем
        st['posts'] = {p['id']: p for p in posts}
        print(f'{name}: запомнил статей: {len(posts)}')
        return
    for p in posts:
        # Новая статья начинается с нуля, поэтому её первые комментарии придут
        rec = st['posts'].setdefault(p['id'], {'comments': 0, 'reactions': 0})
        rec.update(id=p['id'], url=p['url'], title=p['title'])
        if p['comments'] > rec['comments']:
            send_comments(name, st, p, rec, comments, state)
        else:
            rec['comments'] = p['comments']  # часть удалили
        more = p['reactions'] - rec['reactions']
        if more < 0:
            rec['reactions'] = p['reactions']
        elif more and time.time() - rec.get('reacted', 0) >= REACTIONS_EVERY_HOURS * 3600:
            if send(f"👍 <b>{name}</b>: новых реакций: {more}, всего {p['reactions']}\n"
                    f"«{html.escape(p['title'])}»\n{p['url']}"):
                rec['reactions'] = p['reactions']
                rec['reacted'] = time.time()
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
    check_articles('vc.ru', vc_posts, vc_one, None, state)
    if TENCHAT_USER:
        check_articles('TenChat', tenchat_posts, tenchat_one, tenchat_comments, state)
    if os.path.exists(IG_TOKEN_FILE):
        check('Инстаграм', instagram, state)
    save(state)


if __name__ == '__main__':
    main()
