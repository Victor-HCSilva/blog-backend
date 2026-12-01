import pathlib
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))

from core.database import normalize_database_url


class DatabaseUrlTest(unittest.TestCase):
    def test_normalizes_render_postgres_url_for_asyncpg(self):
        url = "postgresql://user:password@host:5432/blog"

        self.assertEqual(
            normalize_database_url(url),
            "postgresql+asyncpg://user:password@host:5432/blog",
        )

    def test_normalizes_legacy_postgres_scheme(self):
        url = "postgres://user:password@host:5432/blog"

        self.assertEqual(
            normalize_database_url(url),
            "postgresql+asyncpg://user:password@host:5432/blog",
        )

    def test_leaves_asyncpg_url_unchanged(self):
        url = "postgresql+asyncpg://user:password@host:5432/blog"

        self.assertEqual(normalize_database_url(url), url)


if __name__ == "__main__":
    unittest.main()
