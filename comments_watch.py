#!/usr/bin/env python3
"""Новые комментарии на YouTube и Rutube -> сообщение в Телеграм-бот.

Работает отдельно от monitor.py: только sendMessage, без getUpdates,
свой файл состояния. Поэтому зависшее решение в monitor.py её не задерживает.
Ключи берутся из окружения: TELEGRAM_TOKEN, CHAT_ID, YOUTUBE_API_KEY.
"""
import fcntl
import html
import json
import os
import sys

import requests

BASE = os.environ.get('COMMENTS_DIR', '/opt/comments')
STATE = os.path.join(BASE, 'state.json')
YT_CHANNEL = os.environ.get('YOUTUBE_CHANNEL_ID', '')
RT_CHANNEL = os.environ.get('RUTUBE_CHANNEL_ID', '25186757')
FAILS_TO_WARN = 18  # около 3 часов при запуске раз в 10 минут


def get(url, **params):
    r = requests.get(url, params=params, timeout=20)
    if r.status_code != 200:
        # Без адреса запроса: в нём ключ.
        raise RuntimeError(f'HTTP {r.status_code}')
    return r.json()


def youtube():
    """Последние 100 веток канала и ответы в них (API отдаёт до 5 на ветку)."""
    data = get('https://www.googleapis.com/youtube/v3/commentThreads',
               part='snippet,replies', maxResults=100, textFormat='plainText',
               allThreadsRelatedToChannelId=YT_CHANNEL,
               key=os.environ['YOUTUBE_API_KEY'])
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
    """Комментарии к 20 последним роликам. Формат неофициальный."""
    videos = get(f'https://rutube.ru/api/video/person/{RT_CHANNEL}/')['results']
    out = []
    for v in videos[:20]:
        data = get(f"https://rutube.ru/api/v3/comments/video/{v['id']}/",
                   client='wdp', sort_by='date_added_desc', limit=20)
        for c in data['results']:
            user = c.get('user') or {}
            if str(user.get('id')) == RT_CHANNEL:
                continue
            out.append({'id': str(c['id']), 'author': user.get('name', ''),
                        'text': c.get('text', ''),
                        'url': f"https://rutube.ru/video/{v['id']}/"})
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


def check(name, fetch, state):
    st = state.setdefault(name, {'seen': None, 'fails': 0})
    try:
        items = fetch()
    except Exception as e:
        # Текст сетевых ошибок содержит адрес с ключом, поэтому пишем только тип.
        reason = str(e) if type(e) is RuntimeError else type(e).__name__
        st['fails'] += 1
        print(f"{name}: ошибка {reason}, подряд {st['fails']}")
        if st['fails'] == FAILS_TO_WARN:
            send(f'⚠️ {name}: комментарии не проверяются около 3 часов ({html.escape(reason)}).')
        return
    st['fails'] = 0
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
    if os.environ.get('YOUTUBE_API_KEY') and YT_CHANNEL:
        check('YouTube', youtube, state)
    check('Rutube', rutube, state)
    save(state)


if __name__ == '__main__':
    main()
