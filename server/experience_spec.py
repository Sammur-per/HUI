"""Finite follow-up events grounded in performed actions, never executable code."""
import copy
import json
from world_spec import ROOT, validate, require, keys, text, identifier, number

REGISTRY = json.loads((ROOT/"data/world_engine/experience_registry.json").read_text(encoding="utf-8"))

BEHAVIORS = {"mother":{"watch","rest"},"squirrel":{"dig","listen"},"berry":{"rest"}}

def validate_event(value, spec):
    keys(value,["schema_version","id","beat","title","message","environment","npc","choices"],["provenance"])
    require(type(value["schema_version"]) is int and value["schema_version"]==1,"Unsupported event version")
    require(identifier(value["id"]) and isinstance(value["beat"],str) and value["beat"] in REGISTRY["beats"],"Unknown event beat")
    beat=REGISTRY["beats"][value["beat"]]
    require(value["title"]==beat["title"] and value["message"]==beat["message"],"Ungrounded narrative")
    keys(value["environment"],["weather","light"])
    require(value["environment"]["weather"] in ("still","breeze") and value["environment"]["light"] in ("day","dusk"),"Unsafe environment")
    keys(value["npc"],["entity","behavior"])
    entity=next((e for e in spec["entities"] if e["id"]==value["npc"]["entity"]),None)
    require(entity is not None and value["npc"]["behavior"] in BEHAVIORS[entity["type"]],"Invalid NPC behavior")
    require(beat["npc_type"] in ("any",entity["type"]) and beat["behavior"] in ("any",value["npc"]["behavior"]) and value["environment"]["weather"]==beat["weather"],"Narrative must match actual state")
    require(isinstance(value["choices"],list) and len(value["choices"])==2,"Need two finite choices")
    ids=set()
    for choice in value["choices"]:
        keys(choice,["id","label","energy_delta"])
        require(identifier(choice["id"]) and choice["id"] not in ids and text(choice["label"],36),"Invalid choice")
        require(choice["id"] in REGISTRY["choices"],"Unknown choice action")
        known=REGISTRY["choices"][choice["id"]]
        require(type(choice["energy_delta"]) is int and choice["energy_delta"]==known["energy_delta"] and choice["label"]==known["label"],"Choice must match executable action")
        ids.add(choice["id"])
    if "provenance" in value:
        keys(value["provenance"],["source","model","request_id"])
        require(value["provenance"]["source"] in ("ai","offline_rule") and text(value["provenance"]["model"],100) and isinstance(value["provenance"]["request_id"],str) and len(value["provenance"]["request_id"])<=160,"Invalid event provenance")
    return copy.deepcopy(value)

def validate_context(body):
    keys(body,["spec","experience"])
    spec=validate(body["spec"])
    context=body["experience"]
    keys(context,["session_id","sequence","elapsed_seconds","actions","visited_regions","events"])
    require(text(context["session_id"],100),"Invalid session")
    require(type(context["sequence"]) is int and 0<=context["sequence"]<3,"Event limit reached")
    require(number(context["elapsed_seconds"],12,86400*30),"Invalid elapsed time")
    require(isinstance(context["actions"],list) and len(context["actions"])<=256,"Invalid action trace")
    require(isinstance(context["events"],list) and len(context["events"])==context["sequence"],"Invalid prior events")
    regions={r["id"]:r["name"] for r in spec["regions"]}
    visits=context["visited_regions"]
    require(isinstance(visits,list) and len(visits)<=len(regions) and all(isinstance(v,str) and v in regions for v in visits) and len(set(visits))==len(visits),"Unknown visited region")
    rules={(r["target"],r["action"]):r for r in spec["rules"]}
    uses={}; food=spec["resources"]["food"]; performed=[]
    names={e["id"]:e["name"] for e in spec["entities"]}
    for action in context["actions"]:
        keys(action,["target","action"])
        require(isinstance(action["target"],str) and isinstance(action["action"],str),"Invalid action")
        pair=(action["target"],action["action"])
        require(pair in rules,"Unknown performed action")
        rule=rules[pair];uses[pair]=uses.get(pair,0)+1;food+=rule["food_delta"]
        require(uses[pair]<=rule["max_uses"] and food>=0,"Impossible performed action")
        performed.append({"target":names[action["target"]],"action":action["action"]})
    choices=[]
    for record in context["events"]:
        keys(record,["event","choice"])
        event=validate_event(record["event"],spec)
        require(isinstance(record["choice"],str) and record["choice"] in ["","__dismissed",*[c["id"] for c in event["choices"]]],"Unknown prior choice")
        for choice in event["choices"]:
            if choice["id"]==record["choice"]:choices.append(choice["label"])
    summary={"identity":spec["identity"],"performed_actions":performed,"visited_places":[regions[v] for v in visits],"actual_choices":choices,"food":food,"elapsed_seconds":context["elapsed_seconds"]}
    return spec,context,summary
