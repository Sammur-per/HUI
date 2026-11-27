"""Local-only DeepSeek gateway. No API secrets are sent to the Godot client."""
import ctypes
import hashlib
import json
import os
import threading
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from world_spec import ROOT, CONTRACT, InvalidSpec, validate
from experience_spec import REGISTRY, validate_context, validate_event

MODEL = os.environ.get("DEEPSEEK_MODEL", "deepseek-flash")
CACHE = ROOT / "server/.cache"
LOCK = threading.Lock()
EXAMPLE = json.loads((ROOT / "data/world_engine/offline_fox.json").read_text(encoding="utf-8"))

def load_key():
    key=os.environ.get("DEEPSEEK_API_KEY","").strip()
    if key:return key
    if os.name!="nt":return ""
    path=Path(os.environ.get("LOCALAPPDATA",""))/"HUI/credentials/deepseek.dpapi"
    if not path.is_file():return ""
    class Blob(ctypes.Structure):
        _fields_=[("size",ctypes.c_uint32),("data",ctypes.POINTER(ctypes.c_ubyte))]
    try:
        encrypted=bytes.fromhex(path.read_text(encoding="utf-8"))
        buffer=ctypes.create_string_buffer(encrypted)
        source=Blob(len(encrypted),ctypes.cast(buffer,ctypes.POINTER(ctypes.c_ubyte)))
        destination=Blob()
        ok=ctypes.windll.crypt32.CryptUnprotectData(ctypes.byref(source),None,None,None,None,0,ctypes.byref(destination))
        if not ok:return ""
        try:return ctypes.string_at(destination.data,destination.size).decode("utf-16-le").strip()
        finally:ctypes.windll.kernel32.LocalFree(destination.data)
    except (OSError,ValueError,UnicodeError):return ""

def parse_json(raw):
    def reject_constant(_value):raise ValueError("Non-finite number")
    return json.loads(raw,parse_constant=reject_constant)

def generate(prompt):
    if not isinstance(prompt,str) or not 1<=len(prompt.strip())<=500:
        raise InvalidSpec("Describe the desired identity in 1–500 characters")
    signature=hashlib.sha256(("worldspec-v1-fox-1"+MODEL+json.dumps(CONTRACT,sort_keys=True)+prompt.strip()).encode()).hexdigest()
    file=CACHE/(signature+".json")
    if file.is_file():
        result=parse_json(file.read_text(encoding="utf-8"));validate(result["spec"])
        result["cached"]=True;result["usage"]=[];return result
    key=load_key()
    if not key:raise RuntimeError("credentials_missing")
    if not LOCK.acquire(blocking=False):raise RuntimeError("generation_busy")
    try:
        base={k:v for k,v in EXAMPLE.items() if k!="provenance"}
        system=("You design playable HUI WorldSpec v1 JSON data, never executable code. "
                "Only the forest_fox_v1 animal/explore template is currently supported. "
                "For a non-fox identity return {\"unsupported\":true,\"reason\":\"Chinese explanation\"}; do not disguise other identities as foxes. "
                "For a fox, use the exact example structure; create Chinese identity, names, wish, interactions and finite achievable objectives appropriate to the input. "
                "Keep assets, type enums, size, spawn and fact IDs on the contract whitelist. "
                "Map region links must be bidirectional and connected. One home and one entity per region anchor. "
                "Every objective must have a matching rule with sufficient max_uses and food/energy. "
                "Facts are references only, do not claim verification. No provenance field; the server supplies it. "
                "Do not include URLs, paths, scripts or commands. Return only one JSON object.\n"
                +"CONTRACT="+json.dumps(CONTRACT,ensure_ascii=False)+"\nEXAMPLE="+json.dumps(base,ensure_ascii=False))
        messages=[{"role":"system","content":system},{"role":"user","content":prompt.strip()}]
        usage=[]
        for attempt in range(2):
            payload={"model":MODEL,"messages":messages,"response_format":{"type":"json_object"},"thinking":{"type":"disabled"},"max_tokens":4096,"temperature":0.65}
            request=urllib.request.Request("https://api.deepseek.com/chat/completions",data=json.dumps(payload).encode(),headers={"Authorization":"Bearer "+key,"Content-Type":"application/json"})
            try:
                with urllib.request.urlopen(request,timeout=75) as response:
                    raw=response.read(262145)
                if len(raw)>262144:raise RuntimeError("response_too_large")
                answer=parse_json(raw)
            except urllib.error.HTTPError as error:
                raise RuntimeError("provider_http_"+str(error.code)) from None
            except (urllib.error.URLError,TimeoutError):
                raise RuntimeError("provider_unavailable") from None
            usage.append({k:int(v) for k,v in answer.get("usage",{}).items() if k in ["prompt_tokens","completion_tokens","total_tokens"] and isinstance(v,int)})
            content=answer["choices"][0]["message"]["content"]
            try:
                spec=parse_json(content)
                if isinstance(spec,dict) and spec.get("unsupported") is True:
                    return {"ok":False,"error":"unsupported_identity","message":str(spec.get("reason","此类体验尚未支持。"))[:240],"usage":usage}
                spec=validate(spec)
                spec["id"]="world_"+signature[:16]
                spec["name"]=spec["identity"]["object"]
                spec["provenance"]={"source":"ai","model":answer.get("model",MODEL),"created_at":datetime.now(timezone.utc).isoformat(),"request_id":str(answer.get("id",""))}
            except (InvalidSpec,ValueError,TypeError,KeyError) as error:
                if attempt==1:raise RuntimeError("invalid_ai_world") from None
                messages.extend([{"role":"assistant","content":content[:18000]},{"role":"user","content":"Repair this JSON WorldSpec validation error: "+str(error)[:300]}])
                continue
            result={"ok":True,"spec":spec,"cached":False,"usage":usage}
            CACHE.mkdir(exist_ok=True)
            temp=file.with_suffix(".tmp");temp.write_text(json.dumps(result,ensure_ascii=False),encoding="utf-8");os.replace(temp,file)
            return result
        raise RuntimeError("generation_failed")
    finally:LOCK.release()

EVENT_REQUESTS = {}

def _provider_json(messages):
    key=load_key()
    if not key:raise RuntimeError("credentials_missing")
    payload={"model":MODEL,"messages":messages,"response_format":{"type":"json_object"},"thinking":{"type":"disabled"},"max_tokens":1200,"temperature":0.55}
    request=urllib.request.Request("https://api.deepseek.com/chat/completions",data=json.dumps(payload).encode(),headers={"Authorization":"Bearer "+key,"Content-Type":"application/json"})
    try:
        with urllib.request.urlopen(request,timeout=45) as response:raw=response.read(65537)
        if len(raw)>65536:raise RuntimeError("response_too_large")
        answer=parse_json(raw)
        usage={k:v for k,v in answer.get("usage",{}).items() if k in ("prompt_tokens","completion_tokens","total_tokens") and type(v) is int}
        return answer["choices"][0]["message"]["content"],usage,str(answer.get("id",""))[:160],str(answer.get("model",MODEL))[:100]
    except urllib.error.HTTPError as error:raise RuntimeError("provider_http_"+str(error.code)) from None
    except (urllib.error.URLError,TimeoutError):raise RuntimeError("provider_unavailable") from None

def generate_event(body, provider=None):
    spec,context,summary=validate_context(body)
    stable={"model":MODEL,"spec":spec,"session_id":context["session_id"],"sequence":context["sequence"],"actions":context["actions"],"visits":context["visited_regions"],"events":context["events"]}
    signature=hashlib.sha256(("experience-v1-2-grounded"+json.dumps(stable,sort_keys=True,ensure_ascii=False)).encode()).hexdigest()
    file=CACHE/("event_"+signature+".json")
    if file.is_file():
        result=parse_json(file.read_text(encoding="utf-8"));validate_event(result["event"],spec)
        result["cached"]=True;result["usage"]=[];return result
    if not LOCK.acquire(blocking=False):raise RuntimeError("generation_busy")
    try:
        now=time.monotonic();session=context["session_id"]
        count,last=EVENT_REQUESTS.get(session,(0,-1000))
        if count>=3 or now-last<30:raise RuntimeError("event_rate_limited")
        if len(EVENT_REQUESTS)>1000:
            for old in [k for k,v in EVENT_REQUESTS.items() if now-v[1]>1800]:EVENT_REQUESTS.pop(old,None)
        EVENT_REQUESTS[session]=(count+1,now)
        template={"schema_version":1,"id":"forest_moment","beat":"mother_watches","title":REGISTRY["beats"]["mother_watches"]["title"],"message":REGISTRY["beats"]["mother_watches"]["message"],"environment":{"weather":"still","light":"day"},"npc":{"entity":spec["return"]["entity"],"behavior":"watch"},"choices":[{"id":"listen","label":"停下倾听","energy_delta":1},{"id":"continue","label":"继续探索","energy_delta":0}]}
        template["choices"]=[dict(id=id,**REGISTRY["choices"][id]) for id in ("listen","continue")]
        system=("Select one executable HUI forest follow-up beat from REGISTRY based on actual experience, JSON only. "
                "Ground the response in ACTUAL_EXPERIENCE only. Never claim an unperformed choice, unseen discovery or invented player achievement. "
                "Offer two optional present-tense choices. No knowledge claims, new goals, food changes, code, paths, commands or extra fields. "
                "Copy title/message exactly from the selected beat. Copy each choice label and energy_delta exactly from REGISTRY. Do not write free narrative. Environment weather must match the beat; light day/dusk. "
                "NPC must exist: mother watch/rest, squirrel dig/listen, berry rest. Energy effects integer -2..3. "
                "Use exact TEMPLATE structure including beat; no provenance.\nREGISTRY="+json.dumps(REGISTRY,ensure_ascii=False)+"\nTEMPLATE="+json.dumps(template,ensure_ascii=False)+"\nENTITIES="+json.dumps(spec["entities"],ensure_ascii=False))
        messages=[{"role":"system","content":system},{"role":"user","content":"ACTUAL_EXPERIENCE="+json.dumps(summary,ensure_ascii=False)}]
        usage=[];complete=provider or _provider_json
        for attempt in range(2):
            content,tokens,request_id,model=complete(messages)
            usage.append(tokens)
            try:
                event=validate_event(parse_json(content),spec)
            except (InvalidSpec,ValueError,TypeError,KeyError):
                if attempt==1:raise RuntimeError("invalid_ai_event") from None
                messages.extend([{"role":"assistant","content":content[:5000]},{"role":"user","content":"Repair JSON to exactly match the finite TEMPLATE contract. No new fields or effects."}]);continue
            event["id"]="event_"+signature[:20]
            event["provenance"]={"source":"ai","model":model,"request_id":request_id}
            result={"ok":True,"event":event,"cached":False,"usage":usage}
            CACHE.mkdir(exist_ok=True)
            temp=file.with_suffix(".tmp");temp.write_text(json.dumps(result,ensure_ascii=False),encoding="utf-8");os.replace(temp,file)
            return result
        raise RuntimeError("event_generation_failed")
    finally:LOCK.release()

class Handler(BaseHTTPRequestHandler):
    def log_message(self,*_args):pass  # Never log prompts, headers or credentials.
    def send(self,status,data):
        raw=json.dumps(data,ensure_ascii=False).encode()
        self.send_response(status);self.send_header("Content-Type","application/json; charset=utf-8")
        self.send_header("Content-Length",str(len(raw)));self.send_header("Cache-Control","no-store");self.end_headers();self.wfile.write(raw)
    def trusted(self):
        return self.headers.get("Host","") in ["127.0.0.1:8788","localhost:8788"] and not self.headers.get("Origin")
    def do_GET(self):
        if not self.trusted():self.send(403,{"ok":False});return
        if self.path=="/health":self.send(200,{"ok":True,"configured":bool(load_key()),"model":MODEL,"schema_version":1});return
        self.send(404,{"ok":False})
    def do_POST(self):
        if not self.trusted():self.send(403,{"ok":False});return
        if self.path not in ("/api/worlds/generate","/api/worlds/event"):self.send(404,{"ok":False});return
        try:
            count=int(self.headers.get("Content-Length","0"))
            if not 0<count<=(65536 if self.path=="/api/worlds/event" else 8192):raise InvalidSpec("Request too large")
            body=parse_json(self.rfile.read(count))
            if self.path=="/api/worlds/event":
                result=generate_event(body)
            else:
                if not isinstance(body,dict) or set(body)!={"prompt"}:raise InvalidSpec("Invalid request")
                result=generate(body["prompt"])
            self.send(200,result)
        except (InvalidSpec,ValueError,TypeError):self.send(400,{"ok":False,"error":"invalid_request"})
        except RuntimeError as error:self.send(503,{"ok":False,"error":str(error)})
        except Exception:self.send(502,{"ok":False,"error":"invalid_provider_response"})

if __name__=="__main__":
    print("HUI world proxy: http://127.0.0.1:8788 (local only)",flush=True)
    ThreadingHTTPServer(("127.0.0.1",8788),Handler).serve_forever()
