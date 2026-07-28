"""
Exchange a GitHub App private key (.pem) for a short-lived installation token.

Usage:
  python scripts/get_token_from_pem.py ^
    --app-id 123456 ^
    --installation-id 987654 ^
    --pem-path .secrets/github-app.pem

Prints the token to stdout (suitable for $env:GH_TOKEN = ...).
"""

from __future__ import annotations

import argparse
import sys
import time
from pathlib import Path

import jwt
import requests


def build_app_jwt(app_id: str, pem_path: Path) -> str:
    private_key = pem_path.read_text(encoding="utf-8")
    now = int(time.time())
    payload = {
        "iat": now - 60,  # clock skew buffer
        "exp": now + 9 * 60,  # max 10 minutes
        "iss": app_id,
    }
    return jwt.encode(payload, private_key, algorithm="RS256")


def get_installation_token(app_jwt: str, installation_id: str) -> str:
    url = f"https://api.github.com/app/installations/{installation_id}/access_tokens"
    headers = {
        "Authorization": f"Bearer {app_jwt}",
        "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28",
    }
    response = requests.post(url, headers=headers, timeout=30)
    if response.status_code >= 400:
        print(response.text, file=sys.stderr)
        response.raise_for_status()
    return response.json()["token"]


def main() -> None:
    parser = argparse.ArgumentParser(description="GitHub App PEM -> installation token")
    parser.add_argument("--app-id", required=True, help="GitHub App ID")
    parser.add_argument("--installation-id", required=True, help="App installation ID")
    parser.add_argument("--pem-path", required=True, type=Path, help="Path to private key .pem")
    args = parser.parse_args()

    if not args.pem_path.is_file():
        print(f"PEM not found: {args.pem_path}", file=sys.stderr)
        sys.exit(1)

    app_jwt = build_app_jwt(args.app_id, args.pem_path)
    token = get_installation_token(app_jwt, args.installation_id)
    print(token)


if __name__ == "__main__":
    main()
