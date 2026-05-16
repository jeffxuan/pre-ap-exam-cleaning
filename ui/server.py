#!/usr/bin/env python3
from __future__ import annotations

import json
import mimetypes
import os
import secrets
import subprocess
import sys
import threading
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse


class ExamCleanServer(ThreadingHTTPServer):
    def __init__(self, repo_root: Path):
        self.repo_root = repo_root
        self.token = secrets.token_urlsafe(24)
        super().__init__(("127.0.0.1", 0), Handler)


class Handler(BaseHTTPRequestHandler):
    server: ExamCleanServer

    def log_message(self, fmt: str, *args: object) -> None:
        return

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        if parsed.path == "/":
            self._serve_index()
            return
        if parsed.path == "/api/scan":
            if not self._authorized(parsed):
                self._send_text(403, "Forbidden")
                return
            self._send_json(run_examclean(self.server.repo_root, ["--no-report"], "Scan"))
            return
        if parsed.path.startswith("/ui/") or parsed.path.startswith("/assets/"):
            self._serve_static(parsed.path)
            return
        self._send_text(404, "Not found")

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        if not self._authorized(parsed):
            self._send_text(403, "Forbidden")
            return

        if parsed.path == "/api/clean":
            self._send_json(run_examclean(self.server.repo_root, ["--clean"], "Clean All"))
            return
        if parsed.path == "/api/clean-vpn":
            self._send_json(run_examclean(self.server.repo_root, ["--clean-vpn"], "VPN Only"))
            return
        if parsed.path == "/api/open-reports":
            reports = Path.home() / "Documents" / "ExamClean Reports"
            reports.mkdir(parents=True, exist_ok=True)
            subprocess.run(["/usr/bin/open", str(reports)], check=False)
            self._send_json({"action": "Opened Reports", "risk_count": 0, "findings": [], "output": "", "report": str(reports)})
            return
        if parsed.path == "/api/shutdown":
            self._send_json({"ok": True})
            threading.Thread(target=self.server.shutdown, daemon=True).start()
            return
        self._send_text(404, "Not found")

    def _authorized(self, parsed) -> bool:
        query = parse_qs(parsed.query)
        return query.get("token", [""])[0] == self.server.token

    def _serve_index(self) -> None:
        path = self.server.repo_root / "ui" / "index.html"
        html = path.read_text(encoding="utf-8").replace("__EXAMCLEAN_TOKEN__", self.server.token)
        self._send_bytes(200, html.encode("utf-8"), "text/html; charset=utf-8")

    def _serve_static(self, request_path: str) -> None:
        relative = request_path.lstrip("/")
        path = (self.server.repo_root / relative).resolve()
        if not str(path).startswith(str(self.server.repo_root.resolve())) or not path.is_file():
            self._send_text(404, "Not found")
            return
        content_type = mimetypes.guess_type(path.name)[0] or "application/octet-stream"
        self._send_bytes(200, path.read_bytes(), content_type)

    def _send_json(self, payload: dict) -> None:
        self._send_bytes(200, json.dumps(payload).encode("utf-8"), "application/json")

    def _send_text(self, status: int, text: str) -> None:
        self._send_bytes(status, text.encode("utf-8"), "text/plain; charset=utf-8")

    def _send_bytes(self, status: int, body: bytes, content_type: str) -> None:
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)


def run_examclean(repo_root: Path, args: list[str], action: str) -> dict:
    script = repo_root / "bin" / "examclean"
    result = subprocess.run(
        [str(script), *args],
        cwd=str(repo_root),
        text=True,
        capture_output=True,
        timeout=180,
        check=False,
    )
    output = "\n".join(part for part in [result.stdout, result.stderr] if part).strip()
    summary_text = output.split("After cleanup rescan:")[-1]
    findings = parse_findings(summary_text)
    report = parse_report_path(output)
    return {
        "action": action,
        "returncode": result.returncode,
        "risk_count": 0 if "No known risky apps found" in summary_text else len(findings),
        "findings": findings,
        "output": output,
        "report": report,
    }


def parse_findings(text: str) -> list[dict]:
    lines = text.splitlines()
    findings: list[dict] = []
    index = 0
    while index < len(lines):
        line = lines[index]
        if line.startswith("- [") and "] " in line:
            level_code = line[3 : line.index("]")]
            level = {"!": "Critical", "H": "High", "M": "Medium", "L": "Low"}.get(level_code, "Medium")
            name = line.split("] ", 1)[1].strip()
            reason = lines[index + 1].strip() if index + 1 < len(lines) else ""
            process = lines[index + 2].strip() if index + 2 < len(lines) else ""
            findings.append({"level": level, "name": name, "reason": reason, "process": process})
            index += 3
            continue
        index += 1
    return findings


def parse_report_path(text: str) -> str:
    lines = text.splitlines()
    for index, line in enumerate(lines):
        if line.strip() == "Report saved:" and index + 1 < len(lines):
            return lines[index + 1].strip()
    return ""


def main() -> int:
    repo_root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path.cwd()
    server = ExamCleanServer(repo_root)
    url = f"http://127.0.0.1:{server.server_port}/?token={server.token}"
    print(f"ExamClean UI running at {url}", flush=True)
    webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
