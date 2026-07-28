"""Minimal FastAPI app for testing gh branch / PR / merge automation."""

from fastapi import FastAPI

app = FastAPI(title="gh-demo", version="0.1.0")


@app.get("/")
async def root() -> dict[str, str]:
    return {"message": "hello from gh-demo", "status": "ok"}


@app.get("/health")
async def health() -> dict[str, str]:
    return {"status": "healthy"}


@app.get("/version")
async def version() -> dict[str, str]:
    return {"version": "0.1.0"}
