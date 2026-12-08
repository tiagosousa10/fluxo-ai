"""Testes unitários da configuração do servidor."""

from pathlib import Path

import pytest
from pydantic import ValidationError

from sales_coach.config import Settings, Transport, get_settings

DATABASE_URL = "postgresql://leitor:segredo-nao-visivel@localhost:5432/sales_coach"
_ENV_VARS = (
    "DATABASE_URL",
    "BUSINESS_TZ",
    "DEFAULT_CURRENCY",
    "TOOL_TIMEOUT_S",
    "TRANSPORT",
    "CONSULTANT_ID",
    "AUTH_SUBJECT",
)


@pytest.fixture(autouse=True)
def isolated_environment(monkeypatch: pytest.MonkeyPatch, tmp_path) -> None:
    """Isola o ambiente do processo e impede a leitura de um ``.env`` real."""

    for name in _ENV_VARS:
        monkeypatch.delenv(name, raising=False)
    monkeypatch.chdir(tmp_path)
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()


def build_settings(monkeypatch: pytest.MonkeyPatch, **environment: str) -> Settings:
    for name, value in environment.items():
        monkeypatch.setenv(name, value)
    return Settings(_env_file=None)


def test_defaults_for_streamable_http(monkeypatch: pytest.MonkeyPatch) -> None:
    settings = build_settings(
        monkeypatch,
        DATABASE_URL=DATABASE_URL,
        TRANSPORT="streamable-http",
    )

    assert settings.business_tz == "Europe/Lisbon"
    assert settings.default_currency == "EUR"
    assert settings.tool_timeout_s == 8
    assert settings.transport is Transport.STREAMABLE_HTTP
    assert settings.consultant_id is None
    assert settings.auth_subject is None


def test_stdio_identity_from_environment(monkeypatch: pytest.MonkeyPatch) -> None:
    settings = build_settings(
        monkeypatch,
        DATABASE_URL=DATABASE_URL,
        CONSULTANT_ID="7",
        AUTH_SUBJECT="consultor-7",
    )

    assert settings.transport is Transport.STDIO
    assert settings.consultant_id == 7
    assert settings.auth_subject == "consultor-7"


def test_stdio_without_identity_is_rejected(monkeypatch: pytest.MonkeyPatch) -> None:
    with pytest.raises(ValidationError, match="CONSULTANT_ID e AUTH_SUBJECT"):
        build_settings(monkeypatch, DATABASE_URL=DATABASE_URL)


def test_stdio_without_consultant_is_rejected(monkeypatch: pytest.MonkeyPatch) -> None:
    with pytest.raises(ValidationError, match="CONSULTANT_ID"):
        build_settings(
            monkeypatch,
            DATABASE_URL=DATABASE_URL,
            AUTH_SUBJECT="consultor-7",
        )


def test_stdio_without_subject_is_rejected(monkeypatch: pytest.MonkeyPatch) -> None:
    with pytest.raises(ValidationError, match="AUTH_SUBJECT"):
        build_settings(
            monkeypatch,
            DATABASE_URL=DATABASE_URL,
            CONSULTANT_ID="7",
        )


def test_database_url_is_required(monkeypatch: pytest.MonkeyPatch) -> None:
    with pytest.raises(ValidationError, match="database_url"):
        build_settings(monkeypatch, TRANSPORT="streamable-http")


def test_empty_database_url_is_rejected(monkeypatch: pytest.MonkeyPatch) -> None:
    with pytest.raises(ValidationError, match="não pode estar vazia"):
        build_settings(
            monkeypatch,
            DATABASE_URL="",
            TRANSPORT="streamable-http",
        )


@pytest.mark.parametrize("scheme", ["mysql", "sqlite", "http"])
def test_database_url_requires_postgresql_scheme(
    monkeypatch: pytest.MonkeyPatch,
    scheme: str,
) -> None:
    with pytest.raises(ValidationError, match="esquema postgresql"):
        build_settings(
            monkeypatch,
            DATABASE_URL=f"{scheme}://leitor:segredo@localhost/sales_coach",
            TRANSPORT="streamable-http",
        )


def test_postgres_scheme_and_surrounding_spaces_are_accepted(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    settings = build_settings(
        monkeypatch,
        DATABASE_URL="  postgres://leitor:segredo@localhost/sales_coach  ",
        TRANSPORT="streamable-http",
    )

    assert (
        settings.database_url.get_secret_value()
        == "postgres://leitor:segredo@localhost/sales_coach"
    )


@pytest.mark.parametrize(
    "business_tz",
    ["Marte/Olimpo", "/etc/localtime", ""],
)
def test_invalid_business_timezone_is_rejected(
    monkeypatch: pytest.MonkeyPatch,
    business_tz: str,
) -> None:
    with pytest.raises(ValidationError, match="BUSINESS_TZ"):
        build_settings(
            monkeypatch,
            DATABASE_URL=DATABASE_URL,
            TRANSPORT="streamable-http",
            BUSINESS_TZ=business_tz,
        )


def test_valid_business_timezone_is_accepted(monkeypatch: pytest.MonkeyPatch) -> None:
    settings = build_settings(
        monkeypatch,
        DATABASE_URL=DATABASE_URL,
        TRANSPORT="streamable-http",
        BUSINESS_TZ="UTC",
    )

    assert settings.business_tz == "UTC"


@pytest.mark.parametrize("currency", ["eur", "EURO", "EU", "E1R", ""])
def test_invalid_default_currency_is_rejected(
    monkeypatch: pytest.MonkeyPatch,
    currency: str,
) -> None:
    with pytest.raises(ValidationError, match="DEFAULT_CURRENCY"):
        build_settings(
            monkeypatch,
            DATABASE_URL=DATABASE_URL,
            TRANSPORT="streamable-http",
            DEFAULT_CURRENCY=currency,
        )


def test_valid_default_currency_is_accepted(monkeypatch: pytest.MonkeyPatch) -> None:
    settings = build_settings(
        monkeypatch,
        DATABASE_URL=DATABASE_URL,
        TRANSPORT="streamable-http",
        DEFAULT_CURRENCY="USD",
    )

    assert settings.default_currency == "USD"


def test_unknown_transport_is_rejected(monkeypatch: pytest.MonkeyPatch) -> None:
    with pytest.raises(ValidationError, match="transport"):
        build_settings(
            monkeypatch,
            DATABASE_URL=DATABASE_URL,
            TRANSPORT="sse",
        )


@pytest.mark.parametrize("timeout", ["0", "-1", "9", "abc"])
def test_invalid_tool_timeout_is_rejected(
    monkeypatch: pytest.MonkeyPatch,
    timeout: str,
) -> None:
    with pytest.raises(ValidationError, match="tool_timeout_s"):
        build_settings(
            monkeypatch,
            DATABASE_URL=DATABASE_URL,
            TRANSPORT="streamable-http",
            TOOL_TIMEOUT_S=timeout,
        )


def test_fractional_tool_timeout_is_accepted(monkeypatch: pytest.MonkeyPatch) -> None:
    settings = build_settings(
        monkeypatch,
        DATABASE_URL=DATABASE_URL,
        TRANSPORT="streamable-http",
        TOOL_TIMEOUT_S="2.5",
    )

    assert settings.tool_timeout_s == 2.5


@pytest.mark.parametrize("consultant_id", ["0", "abc"])
def test_invalid_consultant_id_is_rejected(
    monkeypatch: pytest.MonkeyPatch,
    consultant_id: str,
) -> None:
    with pytest.raises(ValidationError, match="consultant_id"):
        build_settings(
            monkeypatch,
            DATABASE_URL=DATABASE_URL,
            CONSULTANT_ID=consultant_id,
            AUTH_SUBJECT="consultor-7",
        )


def test_blank_auth_subject_is_rejected(monkeypatch: pytest.MonkeyPatch) -> None:
    with pytest.raises(ValidationError, match="AUTH_SUBJECT"):
        build_settings(
            monkeypatch,
            DATABASE_URL=DATABASE_URL,
            CONSULTANT_ID="7",
            AUTH_SUBJECT="   ",
        )


def test_secret_is_not_exposed_in_repr_or_str(monkeypatch: pytest.MonkeyPatch) -> None:
    settings = build_settings(
        monkeypatch,
        DATABASE_URL=DATABASE_URL,
        TRANSPORT="streamable-http",
    )

    assert "segredo-nao-visivel" not in repr(settings)
    assert "segredo-nao-visivel" not in str(settings)
    assert "segredo-nao-visivel" not in repr(settings.model_dump())


def test_validation_errors_do_not_expose_secret(monkeypatch: pytest.MonkeyPatch) -> None:
    with pytest.raises(ValidationError) as captured:
        build_settings(
            monkeypatch,
            DATABASE_URL="mysql://leitor:segredo-nao-visivel@localhost/sales_coach",
            TRANSPORT="streamable-http",
        )

    assert "segredo" not in str(captured.value)


def test_env_example_matches_settings_fields() -> None:
    example = Path(__file__).resolve().parents[2] / ".env.example"

    env_names = {
        line.split("=", 1)[0].strip()
        for line in example.read_text(encoding="utf-8").splitlines()
        if line.strip() and not line.lstrip().startswith("#")
    }

    assert env_names == {name.upper() for name in Settings.model_fields}
    loaded = Settings(_env_file=example)
    assert loaded.transport is Transport.STDIO
    assert loaded.consultant_id == 1


def test_get_settings_is_cached_and_can_be_reset(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("DATABASE_URL", DATABASE_URL)
    monkeypatch.setenv("TRANSPORT", "streamable-http")

    first = get_settings()
    assert first is get_settings()
    assert first.default_currency == "EUR"

    get_settings.cache_clear()
    monkeypatch.setenv("DEFAULT_CURRENCY", "USD")
    second = get_settings()

    assert second is not first
    assert second.default_currency == "USD"
