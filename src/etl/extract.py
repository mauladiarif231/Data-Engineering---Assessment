import pandas as pd
import json
import os
from src.utils.db import get_db_connection

def _load_to_duckdb(file_path, table_name, read_func, schema="raw"):
    con = get_db_connection()
    try:
        query = f"CREATE OR REPLACE TABLE {schema}.{table_name} AS SELECT * FROM {read_func}('{file_path}')"
        con.execute(query)
        print(f"Loaded {file_path} -> {schema}.{table_name}")
    except Exception as e:
        print(f"Error loading {file_path}: {e}")
    finally:
        con.close()

def load_csv_to_duckdb(file_path, table_name, schema="raw"):
    _load_to_duckdb(file_path, table_name, "read_csv_auto", schema)

def load_json_to_duckdb(file_path, table_name, schema="raw"):
    _load_to_duckdb(file_path, table_name, "read_json_auto", schema)
