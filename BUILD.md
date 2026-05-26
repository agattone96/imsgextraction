# Build

Use only build commands that exist in detected project files.

For JavaScript/TypeScript:
- Check each `package.json`.
- Run `build` only where the script exists.

For Python:
- Check `requirements.txt` or `pyproject.toml`.
- Run tests only where test tooling exists.

Missing build behavior:
UNDEFINED — REQUIRES SPECIFICATION
