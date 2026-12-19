import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from app import create_app


class MusicFlowTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.env = patch.dict(os.environ, {
            "DATABASE_PATH": str(Path(self.temp.name) / "test.sqlite3"),
            "APP_ENV": "development",
        })
        self.env.start()
        app = create_app()
        app.config["TESTING"] = True
        self.client = app.test_client()

    def tearDown(self):
        self.env.stop()
        self.temp.cleanup()

    def session(self):
        return self.client.get("/api/v1/session").get_json()

    def post(self, path, data):
        return self.client.post(path, json=data, headers={"X-CSRF-Token": self.session()["csrf"]})

    def test_library_flow(self):
        catalog = self.client.get("/api/v1/songs?q=Satie").get_json()["songs"]
        self.assertTrue(catalog)
        song_id = catalog[0]["id"]
        token = self.session()["csrf"]
        response = self.client.post("/registro", data={
            "email": "listener@example.com", "password": "music-demo-123",
            "password_confirm": "music-demo-123", "display_name": "Oyente",
            "csrf_token": token,
        })
        self.assertEqual(response.status_code, 302)
        self.assertEqual(self.post(f"/api/v1/favorites/{song_id}", {"saved": True}).status_code, 200)
        playlist = self.post("/api/v1/playlists", {"name": "Relax"}).get_json()["id"]
        self.assertEqual(self.post(f"/api/v1/playlists/{playlist}/songs/{song_id}", {"saved": True}).status_code, 200)
        library = self.client.get("/api/v1/library").get_json()
        self.assertEqual(library["favorites"][0]["id"], song_id)
        detail = self.client.get(f"/api/v1/playlists/{playlist}").get_json()
        self.assertEqual(detail["songs"][0]["id"], song_id)
        self.assertEqual(self.post("/api/v1/me", {"display_name": "Melómano"}).status_code, 200)
        self.assertEqual(self.session()["user"]["display_name"], "Melómano")


if __name__ == "__main__":
    unittest.main()
