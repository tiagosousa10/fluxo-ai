from importlib import import_module

import pytest


@pytest.mark.parametrize(
    "module_name",
    [
        "sales_coach",
        "sales_coach.auth",
        "sales_coach.config",
        "sales_coach.contracts",
        "sales_coach.repositories",
        "sales_coach.server",
        "sales_coach.services",
        "sales_coach.tools",
    ],
)
def test_scaffold_module_is_importable(module_name: str) -> None:
    import_module(module_name)
