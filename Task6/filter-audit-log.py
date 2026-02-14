#!/usr/bin/env python3
"""
Фильтрация audit.log Kubernetes: извлечение подозрительных событий в audit-extract.json.
Использование: python3 filter-audit-log.py audit.log > audit-extract.json
              или: python3 filter-audit-log.py audit.log -o audit-extract.json
"""

import json
import sys
import re
from pathlib import Path


def is_suspicious(entry: dict) -> bool:
    """Определяет, является ли запись подозрительной для отчёта по инциденту."""
    if not isinstance(entry, dict):
        return False
    obj_ref = entry.get("objectRef") or {}
    verb = entry.get("verb", "")
    resource = (obj_ref.get("resource") or "").lower()
    name = (obj_ref.get("name") or "").lower()
    subresource = (obj_ref.get("subresource") or "").lower()

    # Доступ к secrets (get/list)
    if resource == "secrets" and verb in ("get", "list"):
        return True
    # Создание/обновление подов (в т.ч. привилегированных)
    if resource == "pods" and verb in ("create", "update", "patch"):
        return True
    # exec в под (objectRef.subresource или requestURI содержат exec)
    request_uri = (entry.get("requestURI") or "")
    if subresource == "exec" or "/exec" in request_uri or (verb == "create" and resource == "pods" and "exec" in request_uri):
        return True
    # RoleBinding с cluster-admin
    if resource == "rolebindings" and verb in ("create", "update", "patch"):
        return True
    # Удаление (в т.ч. попытка удаления policy)
    if verb == "delete":
        return True
    # ServiceAccount создание (контекст secure-ops/monitoring)
    if resource == "serviceaccounts" and verb in ("create", "update", "patch"):
        return True

    return False


def load_audit_log(path: str):
    """Читает audit.log: либо NDJSON (одна строка — один JSON), либо один JSON массив."""
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        content = f.read().strip()
    if not content:
        return []
    lines = [s.strip() for s in content.split("\n") if s.strip()]
    out = []
    for line in lines:
        if line.startswith("#") or not line:
            continue
        try:
            out.append(json.loads(line))
        except json.JSONDecodeError:
            continue
    return out


def main():
    if len(sys.argv) < 2:
        print("Использование: python3 filter-audit-log.py <audit.log> [-o audit-extract.json]", file=sys.stderr)
        sys.exit(1)
    log_path = None
    out_path = None
    i = 1
    while i < len(sys.argv):
        if sys.argv[i] == "-o" and i + 1 < len(sys.argv):
            out_path = sys.argv[i + 1]
            i += 2
        else:
            log_path = sys.argv[i]
            i += 1
    if not log_path or not Path(log_path).exists():
        print(f"Файл не найден: {log_path}", file=sys.stderr)
        sys.exit(2)
    entries = load_audit_log(log_path)
    suspicious = [e for e in entries if is_suspicious(e)]
    result = {"total_entries": len(entries), "suspicious_count": len(suspicious), "events": suspicious}
    json_str = json.dumps(result, ensure_ascii=False, indent=2)
    if out_path:
        Path(out_path).write_text(json_str, encoding="utf-8")
        print(f"Записано {len(suspicious)} подозрительных событий в {out_path}", file=sys.stderr)
    else:
        print(json_str)


if __name__ == "__main__":
    main()
