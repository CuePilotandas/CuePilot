import unittest

from cuepilot.providers.spotify import spotify_playlist_id, spotify_resource
from cuepilot.providers.youtube import parse_youtube_video_url


class ProviderURLTests(unittest.TestCase):
    def test_spotify_playlist_url(self):
        self.assertEqual(
            spotify_playlist_id("https://open.spotify.com/playlist/abc123"),
            "abc123",
        )

    def test_spotify_track_url(self):
        self.assertEqual(
            spotify_resource("https://open.spotify.com/track/abc123"),
            ("track", "abc123"),
        )

    def test_spotify_track_uri(self):
        self.assertEqual(
            spotify_resource("spotify:track:abc123"),
            ("track", "abc123"),
        )

    def test_spotify_localized_playlist_url(self):
        self.assertEqual(
            spotify_resource("https://open.spotify.com/intl-hu/playlist/abc123"),
            ("playlist", "abc123"),
        )

    def test_youtube_single_video_url(self):
        self.assertEqual(
            parse_youtube_video_url("https://www.youtube.com/watch?v=abcdefghijk"),
            ("abcdefghijk", "https://www.youtube.com/watch?v=abcdefghijk"),
        )

    def test_youtube_short_url(self):
        self.assertEqual(
            parse_youtube_video_url("https://youtu.be/abcdefghijk"),
            ("abcdefghijk", "https://www.youtube.com/watch?v=abcdefghijk"),
        )

    def test_youtube_playlist_is_rejected(self):
        with self.assertRaises(ValueError):
            parse_youtube_video_url("https://www.youtube.com/playlist?list=PL123")

    def test_reject_lookalike_youtube_domain(self):
        with self.assertRaises(ValueError):
            parse_youtube_video_url("https://notyoutube.com/watch?v=abcdefghijk")


if __name__ == "__main__":
    unittest.main()
