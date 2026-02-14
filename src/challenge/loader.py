import os
import re
from src.utils.db import get_db_connection

def sanitize_ddl(content):
    """Sanitizes Postgres DDL for DuckDB compatibility."""
    content = content.lstrip('\ufeff').replace("public.", "")

    # Type mapping
    replacements = [
        (r'bpchar(?:\(\d+\))?', 'VARCHAR'),
        (r'jsonb', 'JSON'),
        (r'int[24]|serial4(?:\s+NOT\s+NULL)?', 'INTEGER'),
        (r'timestamp(?:\(\d+\))?', 'TIMESTAMP'),
        (r'(?:public\.)?(?:customer_gender|slip_status|order_status|staff_group|staff_gender|order_payment_type)', 'VARCHAR'),
        (r'DEFAULT ref\(\d+\)', ''),
        (r'DEFAULT CURRENT_TIMESTAMP', ''),
        (r"DEFAULT '\w+'::\w+", ''),
        (r'::[\w\.]+', '')  # Remove type casts
    ]
    
    for pattern, repl in replacements:
        content = re.sub(pattern, repl, content, flags=re.IGNORECASE)

    # Remove Constraints
    lines = [line for line in content.split('\n') 
             if 'FOREIGN KEY' not in line and 'CREATE UNIQUE INDEX' not in line]
    
    # Fix potential trailing commas
    if lines and lines[-1].strip().endswith(','):
        lines[-1] = lines[-1].rstrip().rstrip(',')
        
    return '\n'.join(lines)

def execute_sql_file(con, file_name, file_path, is_ddl=False):
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            content = f.read()
            
        if is_ddl:
            # DROP Table if exists to avoid errors on retry
            table_name = file_name.replace('.sql', '')
            if table_name == 'order':
                table_name = '"order"'
            
            con.execute(f"DROP TABLE IF EXISTS {table_name}")
            
            content = sanitize_ddl(content)
            # Fix CREATE TABLE order -> CREATE TABLE "order"
            content = re.sub(r'CREATE TABLE order ', 'CREATE TABLE "order" ', content, flags=re.IGNORECASE)
            content = re.sub(r'REFERENCES order ', 'REFERENCES "order" ', content, flags=re.IGNORECASE)
            
        # DuckDB might choke on huge INSERT files if passed as one string? 
        # No, usually fine.
        con.execute(content)
        print(f"Successfully executed {file_path}")
    except Exception as e:
        print(f"Error executing {file_path}: {e}")

def load_challenge_data(base_path="../Challenge"):
    con = get_db_connection()
    
    # 1. Load Structure (DDL)
    ddl_path = os.path.join(base_path, "Structure Table (DDL)")
    # Order matters for FKs? 
    # customer, staff, schedule, room, clinic -> interaction -> slip -> slip_item
    # Let's list files and try to order them.
    # Hardcoded order based on dependencies:
    order_ddl = [
        "staff.sql", "customer.sql", "interaction.sql", 
        "slip.sql", "slip_item.sql", "order.sql", "order_item.sql"
    ]
    
    print("--- Loading DDL ---")
    for file_name in order_ddl:
         full_path = os.path.join(ddl_path, file_name)
         if os.path.exists(full_path):
             execute_sql_file(con, file_name, full_path, is_ddl=True)
         else:
             print(f"Warning: {file_name} not found in DDL folder")

    # 2. Load Rows (Data)
    row_path = os.path.join(base_path, "SQL Row")
    print("--- Loading Data ---")
    # Same order
    for file_name in order_ddl:
         full_path = os.path.join(row_path, file_name)
         if os.path.exists(full_path):
             # These are INSERT statements. 
             # We need to clean them too? 
             # e.g. casts 'MALE'::public.customer_gender
             with open(full_path, 'r', encoding='utf-8') as f:
                 content = f.read()
             
             # Remove casts matches ::sometype
             content = re.sub(r'::[\w\.]+', '', content)
             
             # Also sanitize "public." from INSERT INTO public.customer
             content = content.replace("public.", "")
             # Handle reserved keyword "order" in INSERT
             content = re.sub(r'INSERT INTO order ', 'INSERT INTO "order" ', content, flags=re.IGNORECASE)
             content = re.sub(r'INSERT INTO public.order ', 'INSERT INTO "order" ', content, flags=re.IGNORECASE)
             
             try:
                con.execute(content)
                print(f"Loaded data for {file_name}")
             except Exception as e:
                 print(f"Error loading data {file_name}: {e}")

    con.close()

if __name__ == "__main__":
    load_challenge_data()
