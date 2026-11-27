import copy
import json
import unittest
from world_spec import ROOT, InvalidSpec, validate
from world_server import parse_json

class WorldSpecTests(unittest.TestCase):
    def setUp(self):
        self.spec=json.loads((ROOT/"data/world_engine/offline_fox.json").read_text(encoding="utf-8"))
    def test_valid_example_is_explicitly_offline(self):
        result=validate(self.spec)
        self.assertEqual(result["provenance"]["source"],"offline_example")
        self.assertIsNot(result,self.spec)
    def test_unreachable_map(self):
        self.spec["regions"][0]["links"]=[]
        with self.assertRaises(InvalidSpec):validate(self.spec)
    def test_code_and_asset_injection(self):
        for key,value in [("script","os.execute('bad')"),("scene_path","res://other.gd")]:
            spec=copy.deepcopy(self.spec);spec[key]=value
            with self.assertRaises(InvalidSpec):validate(spec)
        self.spec["assets"]["player"]="../../key"
        with self.assertRaises(InvalidSpec):validate(self.spec)
    def test_unknown_action(self):
        self.spec["entities"][0]["actions"].append("execute_script")
        with self.assertRaises(InvalidSpec):validate(self.spec)
    def test_objective_exceeds_resources(self):
        self.spec["objectives"][0]["count"]=3
        with self.assertRaises(InvalidSpec):validate(self.spec)
    def test_unsupported_future_version(self):
        self.spec["schema_version"]=2
        with self.assertRaises(InvalidSpec):validate(self.spec)
    def test_identity_cannot_be_reskinned(self):
        self.spec["category"]="object"
        with self.assertRaises(InvalidSpec):validate(self.spec)
    def test_preserve_fact_review_status(self):
        self.spec["knowledge"][0]["verified"]=True
        with self.assertRaises(InvalidSpec):validate(self.spec)
    def test_non_finite_numbers(self):
        self.spec["resources"]["energy"]=float("nan")
        with self.assertRaises(InvalidSpec):validate(self.spec)
        with self.assertRaises(ValueError):parse_json('{"energy":NaN}')

if __name__=="__main__":unittest.main()
