import unittest
from cuepilot.matching import score_match, best_local_match

class MatchingTests(unittest.TestCase):
    def test_exact_title_and_artist_matches(self):
        external = {"title":"Night Drive", "artist":"DJ Example"}
        tracks = [{"id":7,"title":"Night Drive","artist":"DJ Example"}]
        track_id, score = best_local_match(external, tracks)
        self.assertEqual(track_id, 7)
        self.assertGreaterEqual(score, 0.82)

    def test_unrelated_track_is_not_matched(self):
        external = {"title":"Night Drive","artist":"DJ Example"}
        tracks = [{"id":8,"title":"Classical Piano","artist":"Someone Else"}]
        track_id, score = best_local_match(external, tracks)
        self.assertIsNone(track_id)

if __name__ == "__main__":
    unittest.main()
