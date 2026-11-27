import copy
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from world_spec import ROOT, InvalidSpec
from experience_spec import validate_event, validate_context
import world_server

class DynamicExperienceTests(unittest.TestCase):
    def setUp(self):
        self.spec=json.loads((ROOT/"data/world_engine/offline_fox.json").read_text(encoding="utf-8"))
        self.event=json.loads((ROOT/"data/world_engine/offline_event.json").read_text(encoding="utf-8"))
        self.body={"spec":self.spec,"experience":{"session_id":"unit_dynamic_session","sequence":0,"elapsed_seconds":20,"actions":[{"target":"berries","action":"forage"}],"visited_regions":["home","clearing"],"events":[]}}
    def test_performed_actions_only(self):
        _,_,summary=validate_context(self.body)
        self.assertEqual(summary["performed_actions"],[{"target":"浆果丛","action":"forage"}])
        self.assertEqual(summary["actual_choices"],[])
    def test_unknown_action_or_region_rejected(self):
        for field,value in [("actions",[{"target":"squirrel","action":"execute"}]),("visited_regions",["unvisited_citadel"])]:
            body=copy.deepcopy(self.body);body["experience"][field]=value
            with self.assertRaises(InvalidSpec):validate_context(body)
    def test_impossible_action_trace(self):
        self.body["experience"]["actions"]=[{"target":"mother","action":"share"}]
        with self.assertRaises(InvalidSpec):validate_context(self.body)
    def test_unsafe_effects_and_extra_code_rejected(self):
        for field,value in [("script","bad()"),("food_delta",999)]:
            event=copy.deepcopy(self.event);event[field]=value
            with self.assertRaises(InvalidSpec):validate_event(event,self.spec)
        self.event["choices"][0]["energy_delta"]=900
        with self.assertRaises(InvalidSpec):validate_event(self.event,self.spec)
    def test_invented_narrative_rejected(self):
        self.event["message"]="你已经喂饱了母亲。"
        with self.assertRaises(InvalidSpec):validate_event(self.event,self.spec)
    def test_unknown_npc_or_behavior(self):
        self.event["npc"]={"entity":"mother","behavior":"dig"}
        with self.assertRaises(InvalidSpec):validate_event(self.event,self.spec)
    def test_duplicate_choices(self):
        self.event["choices"][1]["id"]=self.event["choices"][0]["id"]
        with self.assertRaises(InvalidSpec):validate_event(self.event,self.spec)
    def test_future_version_rejected(self):
        self.event["schema_version"]=2
        with self.assertRaises(InvalidSpec):validate_event(self.event,self.spec)
    def test_repair_cache_and_rate_limit(self):
        replies=iter([("{bad",{},"repair_1","test"),(json.dumps(self.event),{"total_tokens":12},"repair_2","test")])
        calls=[]
        def provider(messages):calls.append(messages);return next(replies)
        with tempfile.TemporaryDirectory() as folder,patch.object(world_server,"CACHE",Path(folder)),patch.object(world_server,"EVENT_REQUESTS",{}):
            result=world_server.generate_event(self.body,provider)
            self.assertEqual(len(calls),2)
            self.assertEqual(result["event"]["provenance"]["source"],"ai")
            cached=world_server.generate_event(self.body,lambda _:self.fail("Cache must avoid provider call"))
            self.assertTrue(cached["cached"])
            self.assertEqual(cached["usage"],[])
            body=copy.deepcopy(self.body);body["experience"]["actions"].append({"target":"squirrel","action":"observe"})
            with self.assertRaisesRegex(RuntimeError,"event_rate_limited"):world_server.generate_event(body,provider)
    def test_finite_repair_failure(self):
        calls=[]
        def provider(messages):calls.append(messages);return "{}",{},"bad","test"
        with tempfile.TemporaryDirectory() as folder,patch.object(world_server,"CACHE",Path(folder)),patch.object(world_server,"EVENT_REQUESTS",{}):
            with self.assertRaisesRegex(RuntimeError,"invalid_ai_event"):world_server.generate_event(self.body,provider)
        self.assertEqual(len(calls),2)

if __name__=="__main__":unittest.main()
