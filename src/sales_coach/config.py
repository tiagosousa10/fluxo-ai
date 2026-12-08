"""Configuração do servidor MCP do coach de vendas.

As variáveis de ambiente são a única fonte de configuração do processo. A
identidade usada em ``stdio`` é fixada aqui, nunca por argumentos do LLM, e os
segredos ficam em ``SecretStr`` para não aparecerem em ``repr``/logs.
"""

from __future__ import annotations

import re
from enum import StrEnum
from functools import lru_cache
from typing import Self
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from pydantic import Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

_CURRENCY_PATTERN = re.compile(r"[A-Z]{3}")
_POSTGRES_SCHEMES = frozenset({"postgres", "postgresql"})


class Transport(StrEnum):
    """Transportes suportados pelo servidor MCP."""

    STDIO = "stdio"
    STREAMABLE_HTTP = "streamable-http"


class Settings(BaseSettings):
    """Configuração validada a partir do ambiente e de ``.env``."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
        str_strip_whitespace=True,
        hide_input_in_errors=True,
    )

    database_url: SecretStr
    business_tz: str = "Europe/Lisbon"
    default_currency: str = "EUR"
    tool_timeout_s: float = Field(default=8, gt=0, le=8)
    transport: Transport = Transport.STDIO
    consultant_id: int | None = Field(default=None, gt=0)
    auth_subject: str | None = None

    @field_validator("database_url")
    @classmethod
    def _validate_database_url(cls, value: SecretStr) -> SecretStr:
        dsn = value.get_secret_value().strip()
        if not dsn:
            raise ValueError("DATABASE_URL não pode estar vazia")
        scheme = urlsplit(dsn).scheme.lower()
        if scheme not in _POSTGRES_SCHEMES:
            raise ValueError("DATABASE_URL deve usar o esquema postgresql")
        return SecretStr(dsn)

    @field_validator("business_tz")
    @classmethod
    def _validate_business_tz(cls, value: str) -> str:
        if not value or value.startswith("/"):
            raise ValueError("BUSINESS_TZ deve ser um nome IANA, não um caminho")
        try:
            ZoneInfo(value)
        except (ValueError, ZoneInfoNotFoundError) as error:
            raise ValueError("BUSINESS_TZ não é um fuso IANA válido") from error
        return value

    @field_validator("default_currency")
    @classmethod
    def _validate_default_currency(cls, value: str) -> str:
        if _CURRENCY_PATTERN.fullmatch(value) is None:
            raise ValueError(
                "DEFAULT_CURRENCY deve ser um código ISO 4217 de três letras maiúsculas"
            )
        return value

    @field_validator("auth_subject")
    @classmethod
    def _validate_auth_subject(cls, value: str | None) -> str | None:
        if value is not None and not value:
            raise ValueError("AUTH_SUBJECT não pode estar vazio")
        return value

    @model_validator(mode="after")
    def _validate_stdio_identity(self) -> Self:
        if self.transport is not Transport.STDIO:
            return self
        missing = [
            name
            for name, value in (
                ("CONSULTANT_ID", self.consultant_id),
                ("AUTH_SUBJECT", self.auth_subject),
            )
            if value is None
        ]
        if missing:
            raise ValueError("identidade stdio obrigatória: definir " + " e ".join(missing))
        return self


@lru_cache
def get_settings() -> Settings:
    """Devolve a configuração do processo, carregada uma única vez."""

    return Settings()
