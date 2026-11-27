"""WorldSpec v1: data-only, finite actions and prevalidated native asset anchors."""
import copy
import json
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONTRACT = json.loads((ROOT / "data/world_engine/contract.json").read_text(encoding="utf-8"))
ID = re.compile(r"^[a-z][a-z0-9_]{1,63}$")
ACTIONS = CONTRACT["actions"]

class InvalidSpec(ValueError):
    pass

def require(condition, reason):
    if not condition:
        raise InvalidSpec(reason)

def number(v, lo, hi):
    return type(v) in (int, float) and math.isfinite(v) and lo <= v <= hi

def text(v, length=240):
    return isinstance(v,str) and 0 < len(v.strip()) <= length

def keys(v, required, optional=()):
    require(isinstance(v,dict), "Expected object")
    require(set(required) <= v.keys() and v.keys() <= set(required)|set(optional), "Unknown or missing fields")

def identifier(v):
    return isinstance(v,str) and ID.fullmatch(v) is not None

def validate(value):
    """Reject unsafe changes; only harmless display defaults may be repaired."""
    s=copy.deepcopy(value)
    keys(s,["schema_version","id","name","identity","template","category","mode","environment","regions","entities","resources","rules","events","knowledge","objectives","return","assets"],["provenance"])
    require(type(s["schema_version"]) is int and s["schema_version"]==1,"Unsupported WorldSpec version")
    require(identifier(s["id"]) and text(s["name"],60),"Invalid identity")
    require(s["template"] in CONTRACT["templates"],"Template not supported yet")
    template=CONTRACT["templates"][s["template"]]
    require(s["category"]==template["category"] and s["mode"]==template["mode"],"Identity/control mode unsupported by this template")
    keys(s["identity"],["object","description","wish"])
    require(all(text(s["identity"][k],400) for k in s["identity"]) and text(s["identity"]["object"],60),"Invalid identity description")
    keys(s["environment"],["asset","size","spawn","seed"])
    require(s["environment"]["asset"]==template["environment"] and s["environment"]["size"]==template["size"],"Unknown environment")
    require(s["environment"]["spawn"]=="home" and number(s["environment"]["seed"],0,2**31-1),"Invalid spawn/seed")
    anchors=template["anchors"]
    require(isinstance(s["regions"],list) and 1<=len(s["regions"])<=8,"Invalid regions")
    regions={}
    for region in s["regions"]:
        keys(region,["id","name","anchor","links"])
        require(identifier(region["id"]) and region["id"] not in regions and text(region["name"],60),"Invalid/duplicate region")
        require(region["anchor"] in anchors and isinstance(region["links"],list),"Invalid region anchor/links")
        regions[region["id"]]=region
    homes=[r["id"] for r in regions.values() if r["anchor"]=="home"]
    require(len(homes)==1,"Exactly one home region required")
    for region in regions.values():
        require(all(isinstance(x,str) and x in regions and region["id"] in regions[x]["links"] for x in region["links"]),"Connections must be valid and bidirectional")
    reached=set(homes);front=list(homes)
    while front:
        for nxt in regions[front.pop()]["links"]:
            if nxt not in reached:reached.add(nxt);front.append(nxt)
    require(len(reached)==len(regions),"Map contains unreachable regions")
    require(isinstance(s["entities"],list) and 2<=len(s["entities"])<=12,"Invalid entity count")
    entities={};occupied=set()
    for e in s["entities"]:
        keys(e,["id","type","name","description","region","actions"])
        require(identifier(e["id"]) and e["id"] not in entities,"Invalid/duplicate entity")
        require(e["type"] in CONTRACT["entity_types"] and e["region"] in regions,"Unknown entity/region")
        require(text(e["name"],60) and text(e["description"],500),"Invalid entity text")
        require(isinstance(e["actions"],list) and e["actions"] and len(set(e["actions"]))==len(e["actions"]) and all(a in ACTIONS for a in e["actions"]),"Unknown action")
        anchor=regions[e["region"]]["anchor"]
        require(anchor not in occupied,"Entities must occupy separate anchors")
        occupied.add(anchor);entities[e["id"]]=e
    keys(s["resources"],["energy","food"])
    require(number(s["resources"]["energy"],10,100) and type(s["resources"]["food"]) is int and 0<=s["resources"]["food"]<=5,"Invalid resources")
    require(isinstance(s["rules"],list) and 1<=len(s["rules"])<=24,"Invalid rules")
    available={};food_supply=s["resources"]["food"]
    for rule in s["rules"]:
        keys(rule,["target","action","energy_delta","food_delta","max_uses"])
        pair=(rule["target"],rule["action"])
        require(rule["target"] in entities and rule["action"] in entities[rule["target"]]["actions"] and pair not in available,"Invalid/duplicate rule")
        require(number(rule["energy_delta"],-10,30) and type(rule["food_delta"]) is int and -1<=rule["food_delta"]<=2,"Unsafe effect")
        require(type(rule["max_uses"]) is int and 1<=rule["max_uses"]<=5,"Rule must have finite uses")
        available[pair]=rule
        food_supply+=max(0,rule["food_delta"])*rule["max_uses"]
    require(isinstance(s["objectives"],list) and 1<=len(s["objectives"])<=6,"Invalid objectives")
    objectives=set();required_food=0;counts={};energy_needed=0
    for goal in s["objectives"]:
        keys(goal,["id","label","target","action","count"])
        require(identifier(goal["id"]) and goal["id"] not in objectives and text(goal["label"],120),"Invalid objective")
        pair=(goal["target"],goal["action"])
        require(pair in available and type(goal["count"]) is int and 1<=goal["count"]<=3,"Objective cannot be executed")
        counts[pair]=counts.get(pair,0)+goal["count"]
        require(counts[pair]<=available[pair]["max_uses"],"Objective exceeds available interactions")
        required_food+=max(0,-available[pair]["food_delta"])*goal["count"]
        energy_needed+=max(0,-available[pair]["energy_delta"])*goal["count"]
        objectives.add(goal["id"])
    require(required_food<=food_supply and energy_needed<=s["resources"]["energy"],"Objectives require unavailable resources")
    keys(s["return"],["entity","requires"])
    require(s["return"]["entity"] in entities and entities[s["return"]["entity"]]["type"]=="mother","Missing safe return target")
    require(isinstance(s["return"]["requires"],list) and set(s["return"]["requires"])==objectives,"Return condition must require all objectives")
    require(isinstance(s["events"],list) and len(s["events"])<=12,"Invalid events")
    for event in s["events"]:
        keys(event,["id","trigger","message","cooldown","max_fires"])
        require(identifier(event["id"]) and event["trigger"] in ["after_action","interval"] and text(event["message"],400),"Invalid event")
        require(number(event["cooldown"],10,180) and type(event["max_fires"]) is int and 1<=event["max_fires"]<=3,"Unsafe event frequency")
    require(isinstance(s["knowledge"],list) and len(s["knowledge"])<=8,"Invalid knowledge")
    for fact in s["knowledge"]:
        keys(fact,["fact_id","target"])
        require(fact["fact_id"] in CONTRACT["fact_ids"] and fact["target"] in entities,"Unknown knowledge reference")
    keys(s["assets"],list(CONTRACT["assets"]))
    require(all(s["assets"][k] in allowed for k,allowed in CONTRACT["assets"].items()),"Asset not on whitelist")
    if "provenance" in s:
        require(isinstance(s["provenance"],dict) and s["provenance"].get("source") in ["ai","offline_example"],"Invalid provenance")
    return s
