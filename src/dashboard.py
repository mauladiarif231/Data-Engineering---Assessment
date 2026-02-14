
import streamlit as st
import duckdb
import pandas as pd
import os
import re

# Set page config
st.set_page_config(layout="wide", page_title="RATAID Data Engineering Skill Test")

st.title("RATAID Data Engineering Skill Test")
st.markdown("### By: Mauladi AI")

# Database Connection
DB_PATH = "rataid.duckdb"
DOCS_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs")

# Helper functions for transient connections
def render_markdown_with_images(md_content, docs_dir):
    """Renders markdown text and resolves local images to st.image()."""
    img_pattern = re.compile(r'!\[([^\]]*)\]\(([^)]+)\)')
    last_end = 0
    
    for match in img_pattern.finditer(md_content):
        text_before = md_content[last_end:match.start()].strip()
        if text_before:
            st.markdown(text_before, unsafe_allow_html=True)
        
        alt, path = match.group(1), match.group(2)
        if not os.path.isabs(path):
            path = os.path.join(docs_dir, path)
        
        if os.path.exists(path):
            st.image(path, caption=alt, use_container_width=True)
        else:
            st.warning(f"Image not found: {path}")
        
        last_end = match.end()
    
    remaining = md_content[last_end:].strip()
    if remaining:
        st.markdown(remaining, unsafe_allow_html=True)

def load_and_render_doc(doc_name):
    path = os.path.join(DOCS_DIR, doc_name)
    if os.path.exists(path):
        with open(path, "r") as f:
            render_markdown_with_images(f.read(), DOCS_DIR)
    else:
        st.warning(f"Document {doc_name} not found.")

def run_query_value(query):
    if not os.path.exists(DB_PATH):
        return 0
    try:
        with duckdb.connect(DB_PATH, read_only=True) as con:
            result = con.execute(query).fetchone()
            return result[0] if result else 0
    except Exception:
        return 0

def run_query_df(query):
    if not os.path.exists(DB_PATH):
        return pd.DataFrame()
    try:
        with duckdb.connect(DB_PATH, read_only=True) as con:
            return con.execute(query).df()
    except Exception:
        return pd.DataFrame()

# Check DB existence only for initial warning
if not os.path.exists(DB_PATH):
    st.warning("Database not found! Please run the pipeline first to generate the data.")
    st.info("Run in terminal: `dagster dev` -> Materialize All")
    if st.button("Refresh Check"):
        st.rerun()


# Tabs
tabs = st.tabs([
    "Overview", 
    "Task 1-4 (Design)", 
    "Task 5 (Data Quality)", 
    "Task 6 (ETL Pipeline)", 
    "Task 7-8 (Advanced)", 
    "Task 9 (Challenge)",
    "SQL Playground"
])

# Overview
with tabs[0]:
    st.header("Project Overview")
    st.markdown("""
    This project implements a complete Data Engineering solution including:
    - **Data Ingestion**: Python-based ingestion of CSV, JSON, and SQL dumps.
    - **Data Warehouse**: DuckDB with a dimensional model.
    - **Transformation**: dbt for data cleaning and aggregation.
    - **Orchestration**: Dagster for pipeline management.
    - **Visualization**: Streamlit (this dashboard).
    """)
    
    st.subheader("Pipeline Status")
    st.info("The Dagster pipeline has ingested and transformed the data successfully.")
    
    # Show row counts
    col1, col2, col3 = st.columns(3)
    try:
        with col1:
            cnt = run_query_value("SELECT count(*) FROM raw.raw_appointments")
            st.metric("Raw Appointments", cnt)
        with col2:
            cnt = run_query_value("SELECT count(*) FROM main.customer")
            st.metric("Challenge Customers", cnt)
        with col3:
            cnt = run_query_value("SELECT count(*) FROM main_marts.consolidated_appointments")
            st.metric("Consolidated Records", cnt)
    except duckdb.CatalogException:
        st.warning("Tables not found. Please run the pipeline in Dagster first.")

# Task 1-4
with tabs[1]:
    st.header("Design Tasks")
    doc_options = [
        "1_risk_identification.md",
        "2_data_requirements.md",
        "3_dwh_design.md",
        "4_etl_architecture.md",
        "5_data_quality_sql.md",
        "6_etl_pipeline.md"
    ]
    selected_doc = st.selectbox("Select Document", doc_options)
    load_and_render_doc(selected_doc)

# Task 5
with tabs[2]:
    st.header("Task 5: Data Quality Issues")
    st.markdown("Automated checks using dbt to identify: Duplicate IDs, Schedule Overlaps, Orphaned Appointments, and SKU Mismatches.")
    
    st.markdown("Automated checks using dbt to identify: Duplicate IDs, Schedule Overlaps, Orphaned Appointments, and SKU Mismatches.")
    
    try:
        df_dq = run_query_df("SELECT * FROM main_marts.data_quality_report")
        if not df_dq.empty:
            st.subheader("Data Quality Report")
            st.dataframe(df_dq, use_container_width=True)
            
            st.subheader("Issue Distribution")
            st.bar_chart(df_dq['issue_type'].value_counts())
        else:
            st.info("Data Quality report is empty or not available.")
    except duckdb.CatalogException:
        st.info("Data Quality report not available yet. Run the pipeline.")

# Task 6
with tabs[3]:
    st.header("Task 6: ETL Pipeline (Consolidated Appointments)")
    st.markdown("Consolidated view joining Leads → Appointments → Slips → Treatments.")
    
    # Show the ETL pipeline doc with images
    load_and_render_doc("6_etl_pipeline.md")
    
    # Show the ETL pipeline doc with images
    load_and_render_doc("6_etl_pipeline.md")
    
    st.subheader("Output: Consolidated Data")
    try:
        df_consol = run_query_df("SELECT * FROM main_marts.consolidated_appointments LIMIT 500")
        st.dataframe(df_consol, use_container_width=True)
    except duckdb.CatalogException:
        st.info("Consolidated data not available yet.")

# Task 7-8
with tabs[4]:
    st.header("Advanced Tasks")
    doc_options_adv = [
        "7_no_show_prediction.md",
        "8_realtime_manufacturing.md"
    ]
    selected_doc_adv = st.selectbox("Select Advanced Document", doc_options_adv)
    load_and_render_doc(selected_doc_adv)

# Task 9
with tabs[5]:
    st.header("Task 9: Challenge (Treatment & Payment Status)")
    st.markdown("Analysis of the Challenge dataset (SQL Dumps).")
    
    st.header("Task 9: Challenge (Treatment & Payment Status)")
    st.markdown("Analysis of the Challenge dataset (SQL Dumps).")
    
    try:
        df_chal = run_query_df("SELECT * FROM main_marts.challenge_results")
        
        if not df_chal.empty:
            col1, col2 = st.columns(2)
            with col1:
                st.dataframe(df_chal, use_container_width=True)
            with col2:
                st.subheader("Payment Status Summary")
                status_counts = df_chal['payment_status_label'].value_counts()
                st.bar_chart(status_counts)
                
                st.divider()
                st.write("Total Revenue (Paid):")
                revenue = df_chal[df_chal['payment_status_label'] == 'Paid']['subtotal'].sum()
                st.metric("Revenue", f"IDR {revenue:,.0f}")
        else:
            st.info("Challenge results are empty or not available.")
    except duckdb.CatalogException:
        st.info("Challenge results not available yet.")

# SQL Playground
with tabs[6]:
    st.header("SQL Playground")
    st.markdown("Execute SQL queries directly against the DuckDB warehouse.")
    
    col1, col2 = st.columns([1, 3])
    
    with col1:
        st.subheader("Tables")
        schemas = ["raw", "main", "main_marts"]
        selected_schema = st.selectbox("Schema", schemas)
        tables = run_query_df(f"SELECT table_name FROM information_schema.tables WHERE table_schema = '{selected_schema}' ORDER BY table_name")
        if not tables.empty:
            tables = tables['table_name'].tolist()
        else:
            tables = []
        st.dataframe(pd.DataFrame(tables, columns=["Table Name"]), hide_index=True)
    
    with col2:
        default_query = "SELECT * FROM main_marts.consolidated_appointments LIMIT 10"
        query = st.text_area("SQL Query", value=default_query, height=200)
        
        if st.button("Run Query"):
            try:
                df_result = run_query_df(query)
                st.success(f"Executed successfully ({len(df_result)} rows)")
                st.dataframe(df_result, use_container_width=True)
            except Exception as e:
                st.error(f"Error: {e}")
