
import os
import sys
import argparse
import subprocess

def run_pipeline():
    print("Starting Dagster Pipeline...")
    # This runs the materialization of all assets defined in definitions.py
    subprocess.run(["dagster", "asset", "materialize", "--select", "*", "-m", "src.definitions"], check=True)

def run_dashboard():
    print("Launching Streamlit Dashboard...")
    subprocess.run(["streamlit", "run", "src/dashboard.py"], check=True)

def main():
    parser = argparse.ArgumentParser(description="RATAID Data Engineer Skill Test CLI")
    parser.add_argument('command', choices=['pipeline', 'dashboard', 'all'], help="Command to run")
    
    args = parser.parse_args()
    
    if args.command == 'pipeline':
        run_pipeline()
    elif args.command == 'dashboard':
        run_dashboard()
    elif args.command == 'all':
        run_pipeline()
        run_dashboard()

if __name__ == "__main__":
    main()
