
import os
import sys

# Add project root to path
sys.path.append(os.path.dirname(os.path.abspath(__file__)) + '/..')

from src.etl.extract import load_csv_to_duckdb, load_json_to_duckdb
from src.challenge.loader import load_challenge_data
from src.utils.db import init_db

# Base paths
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOCK_DATASET = os.path.join(BASE_DIR, "data", "raw")
CHALLENGE_DATASET = os.path.join(BASE_DIR, "data", "challenge")

def ingest_all():
    print("--- Starting Ingestion ---")
    init_db()
    
    # 1. Load Mock Data
    mock_files = {
        "appointments.csv": "raw_appointments",
        "gsheet_manual_adjustments.csv": "raw_manual_adjustments",
        "manufacturing_orders.csv": "raw_manufacturing_orders",
        "medical_records.csv": "raw_medical_records",
        "sales_leads.csv": "raw_sales_leads",
        "schedules.csv": "raw_schedules",
        "slip_treatment.csv": "raw_slip_treatment",
        "slips.csv": "raw_slips",
        "insurance_api_mock.json": "raw_insurance_api"
    }
    
    for filename, table in mock_files.items():
        path = os.path.join(MOCK_DATASET, filename)
        if os.path.exists(path):
            if filename.endswith('.json'):
                load_json_to_duckdb(path, table)
            else:
                load_csv_to_duckdb(path, table)
            
    # 2. Load Challenge Data
    load_challenge_data(CHALLENGE_DATASET)
    print("--- Ingestion Complete ---")

if __name__ == "__main__":
    ingest_all()
