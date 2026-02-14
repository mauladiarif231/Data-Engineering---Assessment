
from dagster import Definitions, load_assets_from_modules
from dagster_dbt import DbtCliResource
from src import assets
from src.assets import dbt_project

# Load assets
all_assets = load_assets_from_modules([assets])

defs = Definitions(
    assets=all_assets,
    resources={
        "dbt": DbtCliResource(project_dir=dbt_project)
    },
)
