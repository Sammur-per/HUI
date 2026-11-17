from pathlib import Path
from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

class Object(BaseModel):
    id: str
    x: int = Field(ge=30, le=690)
    y: int = Field(ge=30, le=390)
    name: str
    text: str
class World(BaseModel):
    title: str
    objects: list[Object] = Field(min_length=2,max_length=8)

app = FastAPI(title="洄 HUI")
@app.get('/api/health')
def health(): return {"status":"ok","mode":"mock"}
@app.get('/api/world', response_model=World)
def world():
    return World(title="诞生 · 颜色醒来的地方",objects=[Object(id="pigment",x=180,y=140,name="颜料师",text="我把颜色交给你。马克笔的笔芯储存墨水，笔尖通过毛细作用引导它流动。"),Object(id="paper",x=550,y=290,name="试色纸",text="选择留下第一道痕迹，或先观察纸的纤维。纸张吸收性会影响墨迹扩散；具体表现取决于纸与墨水配方。")])
app.mount('/',StaticFiles(directory=Path(__file__).resolve().parents[1]/'web',html=True),name='web')
