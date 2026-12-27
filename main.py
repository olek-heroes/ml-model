from fastapi import FastAPI

app = FastAPI(title="EnerShift ML Service")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
