
from dagster import asset, AssetExecutionContext, file_relative_path
from dagster_dbt import DbtCliResource, dbt_assets, DbtProject
import os, sys

sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from src.ingest import ingest_all

dbt_project = DbtProject(project_dir=file_relative_path(__file__, "../rataid_dbt"))

@asset(group_name="raw_layer", compute_kind="python")
def raw_data_ingestion(context: AssetExecutionContext):
    context.log.info("Starting ingestion...")
    ingest_all()
    context.log.info("Ingestion complete.")

@dbt_assets(manifest=dbt_project.manifest_path)
def dbt_analytics(context: AssetExecutionContext, dbt: DbtCliResource):
    yield from dbt.cli(["build"], context=context).stream()
