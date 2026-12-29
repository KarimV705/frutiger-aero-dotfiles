#!/usr/bin/env python3
"""Local desktop integration. No network calls; private state stays outside Git."""
import argparse
import datetime as dt
import fcntl
import json
import os
from pathlib import Path
import re
import sqlite3
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CONFIG = Path(os.environ.get('XDG_CONFIG_HOME', Path.home()/'.config'))
STATE = Path(os.environ.get('XDG_STATE_HOME', Path.home()/'.local/state'))/'aero-xmb'
SETTINGS = CONFIG/'aero-xmb/settings.json'
DEFAULTS = {'theme':'auto','dayStart':7,'nightStart':19,'soundEnabled':True,'soundVolume':0.24,'reducedMotion':False,'clipboardEnabled':True,'dnd':False}

def atomic(path, content, mode=0o600):
    path=Path(path); path.parent.mkdir(parents=True,exist_ok=True)
    fd,tmp=tempfile.mkstemp(prefix='.'+path.name,dir=path.parent)
    try:
        with os.fdopen(fd,'w') as f: f.write(content)
        os.chmod(tmp,mode); os.replace(tmp,path)
    finally:
        if os.path.exists(tmp): os.unlink(tmp)

def settings():
    try: return DEFAULTS | json.loads(SETTINGS.read_text())
    except (OSError,ValueError): return DEFAULTS.copy()

def set_setting(key,value):
    if key not in DEFAULTS: raise ValueError('Unknown setting')
    if key=='theme' and value not in ('auto','light','dark'): raise ValueError('Invalid theme')
    if key in ('dayStart','nightStart') and (type(value)!=int or not 0<=value<24): raise ValueError('Invalid hour')
    if key=='soundVolume' and (not isinstance(value,(int,float)) or not 0<=value<=1): raise ValueError('Invalid volume')
    if isinstance(DEFAULTS[key],bool) and type(value)!=bool: raise ValueError('Expected boolean')
    STATE.mkdir(parents=True,exist_ok=True,mode=0o700)
    with (STATE/'settings.lock').open('w') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        s=settings();s[key]=value
        atomic(SETTINGS,json.dumps(s,ensure_ascii=False,indent=2)+'\n')
    if key=='clipboardEnabled' and not value: clipboard_clear()
    return s

def run(args,**kw):
    return subprocess.run(args,capture_output=True,text=True,timeout=kw.pop('timeout',15),**kw)

def replace_toml(text,section,key,value):
    """Change one scalar, leaving unrelated sections and user preferences intact."""
    header=re.search(r'^\['+re.escape(section)+r'\]\s*$',text,re.M)
    line=f'{key} = {value}\n'
    if not header: return text.rstrip()+f'\n\n[{section}]\n'+line
    start=header.end(); nxt=re.search(r'^\[',text[start:],re.M)
    end=start+nxt.start() if nxt else len(text)
    block=text[start:end]
    pattern=r'^'+re.escape(key)+r'\s*=.*$'
    if re.search(pattern,block,re.M):block=re.sub(pattern,line.rstrip(),block,flags=re.M)
    else: block='\n'+line+block.lstrip('\n')
    return text[:start]+block+text[end:]

def apply_theme(mode):
    if mode not in ('light','dark'): raise ValueError('Invalid theme')
    # Only mutate managed installations, never during the isolated preview.
    if not (CONFIG/'aero-xmb/installed').exists():return {'theme':mode,'applied':False}
    color='#0a79a1' if mode=='light' else '#73d9ec'
    inactive='#8dbbc7' if mode=='light' else '#304e60'
    kdl=f'''layout {{
    focus-ring {{ active-color "{color}"; inactive-color "{inactive}"; }}
    border {{ active-color "{color}"; inactive-color "{inactive}"; }}
    tab-indicator {{ active-color "{color}"; inactive-color "{inactive}"; }}
    insert-hint {{ color "{color}55"; }}
}}
recent-windows {{
    highlight {{ active-color "{color}"; urgent-color "#e48564"; }}
}}
'''
    atomic(CONFIG/'niri/aero-theme.kdl',kdl,0o644)
    hp=CONFIG/'hyprfm/config.toml'
    if hp.exists():atomic(hp,replace_toml(hp.read_text(),'general','theme',json.dumps('aero-'+mode)),0o644)
    ap=ROOT/'config/alacritty/themes'/('aero-'+mode+'.toml')
    if ap.exists():atomic(CONFIG/'alacritty/themes/aero-current.toml',ap.read_text(),0o644)
    for key,val in [('color-scheme','prefer-dark' if mode=='dark' else 'prefer-light'),('gtk-theme','Adwaita-dark' if mode=='dark' else 'Adwaita')]:
        run(['gsettings','set','org.gnome.desktop.interface',key,val])
    gtk=CONFIG/'gtk-3.0/settings.ini'
    if gtk.exists():
        s=gtk.read_text();line='gtk-application-prefer-dark-theme='+('true' if mode=='dark' else 'false')
        s=re.sub(r'^gtk-application-prefer-dark-theme=.*$',line,s,flags=re.M) if 'gtk-application-prefer-dark-theme=' in s else s.rstrip()+'\n'+line+'\n'
        atomic(gtk,s,0o644)
    return {'theme':mode,'applied':True}

def clipboard_db():
    STATE.mkdir(parents=True,exist_ok=True,mode=0o700)
    db=STATE/'clipboard.sqlite'; conn=sqlite3.connect(db,timeout=4)
    os.chmod(db,0o600)
    conn.execute('CREATE TABLE IF NOT EXISTS clips (id INTEGER PRIMARY KEY, text TEXT UNIQUE, touched INTEGER)')
    return conn

def clipboard_store():
    data=sys.stdin.buffer.read(256*1024+1)
    if not settings()['clipboardEnabled'] or os.environ.get('CLIPBOARD_STATE') in ('sensitive','clear','nil'):return
    if len(data)>256*1024 or not data.strip():return
    try:text=data.decode('utf-8')
    except UnicodeError:return
    if '\x00' in text:return
    with clipboard_db() as c:
        c.execute('INSERT INTO clips(text,touched) VALUES(?,?) ON CONFLICT(text) DO UPDATE SET touched=excluded.touched',(text,dt.datetime.now().timestamp()*1000000))
        c.execute('DELETE FROM clips WHERE id NOT IN (SELECT id FROM clips ORDER BY touched DESC LIMIT 50)')

def clipboard_list():
    with clipboard_db() as c:return [{'id':row[0],'title':row[1][:160].replace('\n',' ↵ '),'length':len(row[1])} for row in c.execute('SELECT id,text FROM clips ORDER BY touched DESC LIMIT 50')]

def clipboard_clear():
    with clipboard_db() as c:c.execute('DELETE FROM clips')

def clipboard_copy(clip_id):
    with clipboard_db() as c:row=c.execute('SELECT text FROM clips WHERE id=?',(int(clip_id),)).fetchone()
    if row:subprocess.run(['wl-copy','--type','text/plain;charset=utf-8'],input=row[0].encode(),check=True)
    else:raise ValueError('Clipboard entry expired')

def brightness(delta=None):
    devices=list(Path('/sys/class/backlight').glob('*'))
    if not devices:return {'available':False,'value':0}
    d=devices[0];maximum=int((d/'max_brightness').read_text());current=int((d/'brightness').read_text())
    if delta is not None:
        new=max(maximum//100,min(maximum,round(current+maximum*delta/100)))
        result=run(['busctl','call','org.freedesktop.login1','/org/freedesktop/login1/session/auto','org.freedesktop.login1.Session','SetBrightness','ssu','backlight',d.name,str(new)])
        if result.returncode:raise RuntimeError('Cannot change backlight: '+result.stderr.strip())
        current=new
    return {'available':True,'value':round(current/maximum*100)}

def main():
    p=argparse.ArgumentParser();p.add_argument('action');p.add_argument('args',nargs='*');a=p.parse_args();out=None
    if a.action=='settings':out=settings()
    elif a.action=='init':
        if not SETTINGS.exists():atomic(SETTINGS,json.dumps(DEFAULTS,indent=2)+'\n')
    elif a.action=='set':out=set_setting(a.args[0],json.loads(a.args[1]))
    elif a.action=='theme':out=apply_theme(a.args[0])
    elif a.action=='brightness':out=brightness(float(a.args[0]) if a.args else None)
    elif a.action=='clipboard-store':clipboard_store()
    elif a.action=='clipboard-list':out=clipboard_list()
    elif a.action=='clipboard-clear':clipboard_clear();out=[]
    elif a.action=='clipboard-copy':clipboard_copy(a.args[0])
    elif a.action=='clipboard-remove':
        with clipboard_db() as c:c.execute('DELETE FROM clips WHERE id=?',(int(a.args[0]),))
    elif a.action=='lock':
        if run(['which','swaylock']).returncode:raise RuntimeError('swaylock is not installed')
        subprocess.run(['swaylock','-f','--color','082432','--indicator-radius','72','--ring-color','3f9cb5','--inside-color','0a2d3eee','--line-color','00000000','--text-color','e9faff','--key-hl-color','83e5c4'],check=True)
    else:raise ValueError('Unknown action')
    if out is not None:print(json.dumps(out,ensure_ascii=False))

if __name__=='__main__':
    try:main()
    except Exception as e:
        print(json.dumps({'error':str(e)},ensure_ascii=False));sys.exit(1)
