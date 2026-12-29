import unittest
from cuepilot.providers.spotify import spotify_playlist_id
from cuepilot.providers.youtube import parse_youtube_url, parse_iso_duration

class ProviderURLTests(unittest.TestCase):
    def test_spotify_playlist_url(self):
        self.assertEqual(spotify_playlist_id("https://open.spotify.com/playlist/abc123"), "abc123")

    def test_youtube_playlist_url(self):
        self.assertEqual(parse_youtube_url("https://www.youtube.com/playlist?list=PL123")[0], "PL123")

    def test_youtube_duration(self):
        self.assertEqual(parse_iso_duration("PT1H2M3S"), 3723)

    def test_reject_lookalike_youtube_domain(self):
        with self.assertRaises(ValueError):
            parse_youtube_url("https://notyoutube.com/watch?v=abc123")

if __name__ == "__main__":
    unittest.main()
