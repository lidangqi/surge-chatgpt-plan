#!/usr/bin/env python3
"""Temporary loopback listener for an authorization started on your own iPhone."""
import re
import secrets
import sys
import time
import webbrowser
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlsplit

def validate(link):
    if len(link)>8192 or not link.isascii() or any(ord(c)<33 for c in link):
        raise ValueError
    endpoint, _, query = link.partition('?')
    if endpoint != 'https://auth.openai.com/api/accounts/authorize' or '#' in link:
        raise ValueError
    fields = parse_qs(query, keep_blank_values=True, strict_parsing=True)
    if any(len(vals)!=1 for vals in fields.values()):
        raise ValueError
    values = {k:v[0] for k,v in fields.items()}
    match = re.fullmatch(r'http://127\.0\.0\.1:(\d{5})/auth/callback', values.get('redirect_uri',''))
    if not match or not 49152 <= int(match[1]) <= 65535:
        raise ValueError
    if values.get('code_challenge_method')!='S256' or values.get('resource')!='https://api.openai.com/v1':
        raise ValueError
    for field in ('state','nonce','code_challenge'):
        if not re.fullmatch(r'[A-Za-z0-9_-]{43}',values.get(field,'')):
            raise ValueError
    return int(match[1]), values['state']

class Listener(HTTPServer):
    def get_request(self):
        sock, addr = super().get_request()
        sock.settimeout(3)
        return sock, addr

    def handle_error(self, *args):
        pass  # Keep callback data out of logs.

class Callback(BaseHTTPRequestHandler):
    def log_message(self,*args):
        pass

    def do_GET(self):
        srv = self.server
        if self.headers.get('Host') != '127.0.0.1:'+str(srv.server_port):
            return self.send_error(403)
        if self.path == srv.start and srv.link:
            self.send_response(302)
            self.send_header('Cache-Control','no-store')
            self.send_header('Referrer-Policy','no-referrer')
            self.send_header('Location',srv.link)
            self.end_headers()
            srv.link = None
            return
        if srv.link or not self.path.startswith('/auth/callback?') or '#' in self.path:
            return self.send_error(404)
        params = parse_qs(urlsplit(self.path).query,keep_blank_values=True)
        if params.get('state') != [srv.state] or any(len(v)!=1 for v in params.values()):
            return self.send_error(403)
        nonce = secrets.token_hex(16)
        page = """<!doctype html><html lang="zh"><meta charset=utf-8>
<title>本机回调</title><main><h2>已收到本次登录回调</h2>
<p>仅复制到发起授权的 iPhone 面板。不要分享或截图。校验由 Surge 完成。</p>
<button>复制回调网址</button><p id="result"></p></main>
<script nonce="NONCE">
const answer = location.href;
history.replaceState(null,'','/complete');
document.querySelector('button').onclick = async () => {
  const result = document.querySelector('#result');
  try {
    await navigator.clipboard.writeText(answer);
    result.textContent='已复制。请立即回到 iPhone 粘贴并点「完成授权」，随后覆盖剪贴板。';
  } catch {
    result.textContent='请手动复制下方内容，仅粘贴到自己的 iPhone 面板。';
    const field=document.createElement('textarea');
    field.value=answer; result.append(field); field.select();
  }
};
</script></html>""".replace('NONCE',nonce).encode()
        self.send_response(200)
        self.send_header('Content-Type','text/html; charset=utf-8')
        self.send_header('Cache-Control','no-store')
        self.send_header('Referrer-Policy','no-referrer')
        self.send_header('Content-Security-Policy',"default-src 'none'; frame-ancestors 'none'; script-src 'nonce-"+nonce+"'")
        self.send_header('Content-Length',str(len(page)))
        self.end_headers()
        self.wfile.write(page)
        srv.finished=True

def run(link, launch=webbrowser.open, timeout=600):
    port,state = validate(link)
    with Listener(('127.0.0.1',port),Callback) as srv:
        srv.link, srv.state = link,state
        srv.start = '/start/'+secrets.token_hex(24)
        srv.finished = False
        srv.timeout=1
        end = time.monotonic()+timeout
        if not launch('http://127.0.0.1:'+str(port)+srv.start):
            raise OSError
        while not srv.finished and time.monotonic()<end:
            srv.handle_request()
        return srv.finished

class Start(BaseHTTPRequestHandler):
    def log_message(self,*args):
        pass

    def do_GET(self):
        if self.headers.get('Host') != self.server.host or self.path != '/':
            return self.send_error(404)
        nonce = secrets.token_hex(16)
        page = """<!doctype html><html lang="zh"><meta charset="utf-8">
<title>ChatGPT 会员授权 · Mac 接收页</title>
<style nonce="NONCE">body{max-width:540px;margin:11vh auto;padding:25px;font:17px/1.7 system-ui;color:#18312d;background:#f4f8f7}form{padding:25px;background:white;border-radius:16px}button,input{font:inherit;box-sizing:border-box;width:100%;padding:10px;border:1px solid #b5cdc6;border-radius:10px}button{background:#095e52;color:white;margin-top:15px;cursor:pointer}small{color:#49675f}</style>
<small>SURGE · 本机接收页</small>
<h1>在这台 Mac 上授权</h1>
<p>打开 iPhone 面板，点「使用 ChatGPT 登录」→「复制到 Mac 授权」。手机保留面板，在下方粘贴自己的登录链接。</p>
<form method="post" action="/" autocomplete="off"><input type="hidden" name="check" value="CHECK">
<label>iPhone 生成的登录链接<input required type="text" name="link" placeholder="https://auth.openai.com/…" autocomplete="off" spellcheck="false"></label>
<button>启动本机监听并前往 OpenAI</button></form>
<p><small>只使用自己生成的链接。仅在 auth.openai.com 登录。授权后返回本机页面，复制回调网址到 iPhone。不要在此输入密码或令牌。</small></p></html>""".replace('NONCE',nonce).replace('CHECK',self.server.check).encode()
        self.send_response(200)
        self.send_header('Content-Type','text/html; charset=utf-8')
        self.send_header('Referrer-Policy','same-origin')
        self.send_header('Cache-Control','no-store')
        self.send_header('Content-Security-Policy',"default-src 'none'; frame-ancestors 'none'; style-src 'nonce-"+nonce+"'")
        self.send_header('Content-Length',str(len(page)))
        self.end_headers()
        self.wfile.write(page)

    def do_POST(self):
        srv=self.server
        if self.headers.get('Host')!=srv.host or self.headers.get('Origin')!='http://'+srv.host or self.path!='/':
            return self.send_error(403)
        try:
            size=int(self.headers.get('Content-Length',0))
            if not 0<size<=20000:
                raise ValueError
            fields=parse_qs(self.rfile.read(size).decode('ascii'),strict_parsing=True)
            if fields.get('check')!=[srv.check]:
                return self.send_error(403)
            link=fields.get('link',[''])[0].strip()
            validate(link)
        except ValueError:
            return self.send_error(400,'Go back and paste a fresh sign-in link from your own iPhone panel.')
        def redirect(url):
            self.send_response(303)
            self.send_header("Content-Length","0")
            self.send_header('Cache-Control','no-store')
            self.send_header('Referrer-Policy','no-referrer')
            self.send_header('Location',url)
            self.end_headers()
            self.wfile.flush()
            self.close_connection=True
            srv.done=True
            return True
        try:
            run(link,redirect)
        except OSError:
            if not srv.done:
                self.send_error(409,'Port busy. Generate a new login link.')

def start(launch=webbrowser.open,timeout=1800):
    with Listener(('127.0.0.1',0),Start) as srv:
        srv.host='127.0.0.1:'+str(srv.server_port)
        srv.done=False
        srv.check=secrets.token_hex(24)
        srv.timeout=1
        end=time.monotonic()+timeout
        url='http://'+srv.host+'/'
        print(url,flush=True)
        if launch:
            launch(url)
        while not srv.done and time.monotonic()<end:
            srv.handle_request()

if __name__=='__main__':
    try:
        start(None if '--wait' in sys.argv else webbrowser.open)
    except KeyboardInterrupt:
        pass
