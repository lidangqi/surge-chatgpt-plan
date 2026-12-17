#!/usr/bin/env python3
"""Temporary loopback listener for an authorization started on your own iPhone."""
import getpass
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

if __name__=='__main__':
    print('仅使用你自己的 iPhone 面板生成的登录链接。工具只在本机临时监听，不保存内容。')
    try:
        if not sys.stdin.isatty():
            raise ValueError
        link=getpass.getpass('粘贴「在 Safari 中继续授权」链接后按回车（输入隐藏）：').strip()
        print('请在 Mac 浏览器完成授权，确认登录页为 auth.openai.com。')
        print('已收到回调，监听已关闭。' if run(link) else '已超时，请重新授权。')
    except (ValueError, EOFError):
        print('需要从面板长按复制登录链接，不是 127.0.0.1 回调。')
    except OSError:
        print('端口不可用或浏览器未打开。请重新发起一次授权。')
    except KeyboardInterrupt:
        print('已取消。')
