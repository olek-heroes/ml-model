# syntax=docker/dockerfile:1

FROM ghcr.io/astral-sh/uv:0.11.7 AS uv
# The shared base is an intermediate stage. The runtime declares the OCI labels.
# hadolint ignore=DL3049
FROM python:3.14-slim AS python-base

FROM python-base AS builder
WORKDIR /app

COPY --from=uv /uv /usr/local/bin/uv
COPY .python-version pyproject.toml uv.lock ./
ENV UV_PYTHON_DOWNLOADS=never
RUN uv sync --locked --no-dev

FROM python-base AS runtime
LABEL org.opencontainers.image.title="EnerShift ML Service" \
      org.opencontainers.image.description="Prywatny mikroserwis analityczny EnerShift." \
      org.opencontainers.image.version="0.0.0" \
      org.opencontainers.image.authors="Oliwier Perzyński" \
      org.opencontainers.image.licenses="NOASSERTION" \
      org.opencontainers.image.url="https://github.com/olek-heroes/ml-model" \
      org.opencontainers.image.documentation="https://github.com/olek-heroes/ml-model#docker" \
      org.opencontainers.image.source="https://github.com/olek-heroes/ml-model"

WORKDIR /app
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1
COPY --from=builder /app/.venv ./.venv
COPY main.py ./

USER 1000:1000
EXPOSE 8000/tcp
HEALTHCHECK --interval=5s --timeout=3s --start-period=5s --retries=5 \
    CMD ["/app/.venv/bin/python", "-c", "from urllib.request import urlopen; urlopen('http://127.0.0.1:8000/health', timeout=2).close()"]
CMD ["/app/.venv/bin/python", "-m", "uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
