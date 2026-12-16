"""Local interface for the actual Verilog simulation."""
import argparse
from http.server import BaseHTTPRequestHandler, HTTPServer
import json
import webbrowser
from simulator import ROOT, Session

EVENTS={"+":0x8000,"-":0x8001,"clear":0x8002}

class Bridge:
    def __init__(self):
        self.sim=None
        self.mode=None

    def close(self):
        if self.sim:
            self.sim.close()
            self.sim=None

    def choose(self,mode):
        if mode not in ("pet","rpn"):
            raise ValueError("Выберите игру или калькулятор")
        self.close()
        self.sim=Session(mode)
        self.mode=mode
        return self.sim.step(192)

    def send(self,mode,token):
        if not self.sim or mode!=self.mode:
            raise ValueError("Сначала откройте нужный режим")
        if token is None:
            return self.sim.step(512)
        if mode=="pet":
            event=int(token)
            if event not in (1,2,3):
                raise ValueError("Используйте кнопки 1, 2 или 3")
        elif token in EVENTS:
            event=EVENTS[token]
        else:
            event=int(token)
            if not -16384<=event<=16383:
                raise ValueError("Число должно быть от −16384 до 16383")
            event&=0x7fff
        return self.sim.step(192,event)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port",type=int,default=8790)
    parser.add_argument("--no-browser",action="store_true")
    args=parser.parse_args()
    bridge=Bridge()

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path!="/":
                self.send_error(404)
                return
            self.reply(200,"text/html; charset=utf-8",(ROOT/"ui/index.html").read_bytes())

        def do_POST(self):
            if self.path not in ("/select","/step"):
                self.send_error(404)
                return
            if self.headers.get("Content-Type","").split(";")[0]!="application/json":
                self.send_error(415)
                return
            try:
                length=int(self.headers.get("Content-Length","0"))
                if not 0<length<=1024:
                    raise ValueError("Неверный размер команды")
                obj=json.loads(self.rfile.read(length))
                if not isinstance(obj,dict):
                    raise ValueError("Неверный формат команды")
                mode=obj.get("mode")
                row=bridge.choose(mode) if self.path=="/select" else bridge.send(mode,obj.get("token"))
                self.json_reply(200,row)
            except (ValueError,TypeError) as exc:
                self.json_reply(400,{"error":str(exc)})
            except (OSError,RuntimeError) as exc:
                self.json_reply(500,{"error":str(exc)})

        def json_reply(self,code,obj):
            self.reply(code,"application/json; charset=utf-8",json.dumps(obj,ensure_ascii=False).encode())

        def reply(self,code,content_type,body):
            self.send_response(code)
            self.send_header("Content-Type",content_type)
            self.send_header("Content-Length",str(len(body)))
            self.send_header("Cache-Control","no-store")
            self.end_headers()
            self.wfile.write(body)

        def log_message(self,*args):
            pass

    url=f"http://127.0.0.1:{args.port}/"
    with HTTPServer(("127.0.0.1",args.port),Handler) as server:
        print(f"Verilog SoC: {url}   Ctrl+C to stop",flush=True)
        if not args.no_browser:
            webbrowser.open(url)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
        finally:
            bridge.close()

if __name__=="__main__":
    main()
