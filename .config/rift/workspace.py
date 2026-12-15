#!/opt/homebrew/bin/python3
"""Switch to a global workspace and bring Slack when selecting workspace 3."""
import importlib.util
from pathlib import Path
import subprocess
import sys
import time

spec = importlib.util.spec_from_file_location("focus_app", Path(__file__).with_name("focus-app.py"))
focus_app = importlib.util.module_from_spec(spec)
spec.loader.exec_module(focus_app)
rift = focus_app.rift

SLACK = "com.tinyspeck.slackmacgap"


def switch(number):
    index = number - 1
    rift("execute", "workspace", "switch", str(index))
    if number != 3:
        return

    target = focus_app.find_window(SLACK)
    if target is None:
        focus_app.main(SLACK)
        target = focus_app.find_window(SLACK)
    if target is None:
        raise RuntimeError("Slack has no registered window")

    if target[1]["index"] != index:
        window_id = target[2]["id"]["idx"]
        rift("execute", "workspace", "move-window", str(index), str(window_id), "--follow")
        for _ in range(20):
            target = focus_app.find_window(SLACK)
            if target and target[1]["index"] == index:
                break
            time.sleep(0.05)
        else:
            raise RuntimeError("Slack did not reach workspace 3")
    focus_app.focus(target)


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in {"1", "2", "3", "4"}:
        sys.exit("usage: workspace.py 1|2|3|4")
    focus_app.configure_logging()
    try:
        switch(int(sys.argv[1]))
    except (subprocess.SubprocessError, OSError, ValueError, RuntimeError) as exc:
        focus_app.LOG.error("workspace_failed number=%s error=%s", sys.argv[1], exc)
        sys.exit(str(exc))
