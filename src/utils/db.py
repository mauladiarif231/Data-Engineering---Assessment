import duckdb
import os

DB_PATH = os.getenv("RATAID_DB_PATH", "rataid.duckdb")

def get_db_connection():
    """
    Returns a DuckDB connection to the local database.
    """
    con = duckdb.connect(DB_PATH)
    return con

def init_db():
    """
    Initializes the database with necessary schemas if they don't exist.
    """
    con = get_db_connection()
    con.execute("CREATE SCHEMA IF NOT EXISTS raw;")
    con.close()
