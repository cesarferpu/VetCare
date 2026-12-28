"""PostgreSQL connection and transaction handling for the desktop demo."""
import os
from pathlib import Path

ROLES = {
    "Receptionist": "vetcare_receptionist",
    "Veterinarian": "vetcare_veterinarian",
    "Accountant": "vetcare_accountant",
}


def run_query(profile, statement, params=()):
    """Return (active database role, result rows). Commit or roll back as a unit."""
    import psycopg
    from psycopg import sql
    from dotenv import load_dotenv

    load_dotenv(Path(__file__).resolve().parent.parent / ".env")
    url = os.getenv("DATABASE_URL", "").strip()
    if not url or "<PASSWORD>" in url or "<HOST>" in url:
        raise ValueError("Set DATABASE_URL in the project's .env file first.")
    role = ROLES[profile]
    try:
        with psycopg.connect(url, connect_timeout=10) as conn:
            with conn.cursor() as cur:
                # Restrict the transaction to the selected, predefined group role.
                cur.execute(sql.SQL("SET LOCAL ROLE {}").format(sql.Identifier(role)))
                cur.execute("SET LOCAL statement_timeout = '10s'")
                cur.execute("SELECT current_user")
                active_role = cur.fetchone()[0]
                if active_role != role:
                    raise RuntimeError("Unexpected database role.")
                # Values are always bound separately from the SQL text.
                cur.execute(statement, params)
                rows = cur.fetchall() if cur.description else []
        return active_role, rows
    except psycopg.OperationalError:
        # Avoid displaying credential-bearing connection details.
        raise RuntimeError("Connection failed. Check Neon, DATABASE_URL, and SSL.") from None
    except psycopg.Error as error:
        message = error.diag.message_primary or "Database operation failed."
        raise RuntimeError(f"{message} (SQLSTATE {error.sqlstate or 'unknown'})") from None
