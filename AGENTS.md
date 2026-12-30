# Enershift ML Service

Private analytics microservice for Enershift, built for the HackHeroes competition. It uses Python 3.14, FastAPI, and uv. Coding rules for contributors and coding agents. `CLAUDE.md` is a symlink to this file, so edit only `AGENTS.md`.

## Start Here

1. Look at the closest existing code and follow its structure and naming. The rules below are defaults for when the project has no established pattern.
2. Decide which layer owns the behavior before choosing a file.
3. Create a module or package only when a change needs it.
4. Before finishing, run the formatting, lint, type, and test commands below. Report any check you could not run.

## Commands

Use uv for Python, packages, and scripts. Commit `uv.lock` with every dependency change.

| Command                                     | Purpose                                     |
| ------------------------------------------- | ------------------------------------------- |
| `uv sync --locked`                          | Install dependencies                        |
| `uv run --locked lefthook install`          | Install Git hooks                           |
| `uv run --locked uvicorn main:app --reload` | Start the development server on port 8000   |
| `uv run --locked ruff format .`             | Format files. Add `--check` to only check   |
| `uv run --locked ruff check .`              | Lint files. Add `--fix` to apply fixes      |
| `uv run --locked mypy`                      | Check types in strict mode                  |
| `uv run --locked pytest`                    | Run tests                                   |
| `docker compose up --build --wait`          | Build the image and start it on `127.0.0.1` |

Add runtime packages with `uv add <package>` and development tools with `uv add --dev <package>`. `APP_PORT` sets the host port for Docker Compose and defaults to 8000.

## Project Layout

The service currently consists of `main.py` and its test. As it grows, keep `main.py` as the entry point and move code into a package:

```text
main.py                  # Creates the FastAPI app and registers routers.
ml_service/
├── api/                 # Routers, handlers, and request and response models.
├── services/            # Use cases, such as producing a forecast.
├── models/              # Domain data and the rules that keep it valid.
├── inference/           # Loading trained models and running predictions.
├── clients/             # Connections to other services and providers.
└── configuration.py     # Validated, read-only settings.
tests/                   # pytest suites that mirror the package.
```

When you add the package, also:

- Copy it into the image in the `Dockerfile`, which currently copies only `main.py`.
- Add it to `files` under `[tool.mypy]` in `pyproject.toml`, so it is type-checked.

## Layer Boundaries

The usual flow is `router → handler → service → inference or client`.

| Layer     | Owns                                                                        |
| --------- | --------------------------------------------------------------------------- |
| Router    | Paths, methods, and shared dependencies                                     |
| Handler   | Validating input, calling a service, and mapping results and errors to HTTP |
| Service   | One use case: rules, decisions, and coordination                            |
| Inference | Loading a trained model, preparing features, and returning predictions      |
| Client    | The connection or protocol of another service or provider                   |
| Model     | Data and the rules that keep it valid                                       |

- **Dependencies:** keep FastAPI requests, responses, and status codes out of services and inference code.
- **Errors:** raise application errors in services, and translate them into HTTP responses in handlers or a central exception handler.

## Code Design

- Annotate every parameter and return value. mypy runs in strict mode, so avoid `Any` and explain every `# type: ignore` in a comment.
- Follow Python naming: `snake_case` for modules, functions, and variables, `PascalCase` for classes, and `UPPER_CASE` for constants.
- Use a function for a stateless operation. Use a class when an operation needs state or injected dependencies.
- Prefer composition over inheritance, and prefix internal names with an underscore.
- Use Pydantic models for data that crosses the HTTP boundary, and frozen dataclasses for internal values.
- Keep importing a module free of side effects such as network calls or loading a trained model.

## HTTP and Runtime

- Keep `GET /health` returning exactly `{"status": "ok"}` without authentication. The image health check calls it, and CI compares the response body.
- Declare a request and a response model for every endpoint, with explicit limits on sizes and ranges.
- Declare handlers that run blocking or CPU-heavy work, such as inference, with `def`. Use `async def` only when everything inside is non-blocking.
- Validate required configuration before accepting traffic, and read credentials from the environment.
- Set a timeout on every outbound call. Retry only transient failures of operations that are safe to repeat.
- Keep internal details out of responses, and keep credentials and sensitive payloads out of logs.
- The service is private. In production, only the backend reaches it over the internal `analytics_private` network, so do not expose it publicly.

## Machine Learning

- Load a trained model once at startup, through the FastAPI lifespan, and reuse it across requests.
- Use the same feature preparation code for training and inference.
- Fix random seeds, and record the data, parameters, and package versions needed to reproduce a trained model.
- Do not commit datasets or large model files without agreeing on where to store them.
- Never load model files from untrusted sources. Formats such as pickle can run arbitrary code.

## Docstrings

Document public modules, classes, and functions whose purpose is not obvious from the signature. Start with a one-line summary, and describe units, constraints, and raised errors when callers need them.

```python
def average_power(energy_kwh: float, hours: float) -> float:
    """Return the average power in kilowatts.

    Raises:
        ValueError: If the duration is not positive.
    """
    if hours <= 0:
        raise ValueError("Duration must be positive.")
    return energy_kwh / hours
```

Write comments, documentation, and commits in English. Comments are full sentences that end with a period and explain a purpose or constraint, not what the line already says.

## Testing

- Write automated tests only when they are explicitly requested. Always run the existing tests that cover your change.
- Put tests in `tests/` as `test_*.py`. Use FastAPI's `TestClient` as a context manager, so startup and shutdown run too.
- Assert observable results. Use fixed inputs and seeds, and compare predictions with a tolerance.
- Each test must pass on its own and as part of the suite.

## Commits and Secrets

- Use [Conventional Commits](https://www.conventionalcommits.org/), such as `feat(api): add consumption forecast`. A Git hook checks every message.
- Never commit credentials. Commit only `.env.example` and `.env.*.example` files with placeholder values, and add every new variable to `.env.example`.
