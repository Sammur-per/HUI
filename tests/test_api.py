import unittest
from fastapi.testclient import TestClient
from backend.app import app,World
from pydantic import ValidationError
class API(unittest.TestCase):
 def test_world(self):
  c=TestClient(app)
  self.assertEqual(c.get('/api/health').json()['mode'],'mock')
  self.assertEqual(len(World.model_validate(c.get('/api/world').json()).objects),2)
  self.assertEqual(c.get('/').status_code,200)
 def test_invalid(self):
  with self.assertRaises(ValidationError): World(title='bad',objects=[])
