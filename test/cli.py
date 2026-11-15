"""Run each command with dash and check temp cleanup."""
import os
import pathlib
import signal
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]


def run(*args, ok=True):
    scratch = tempfile.TemporaryDirectory(prefix='torrent scratch ')
    env = dict(os.environ, TMPDIR=scratch.name)
    process = subprocess.Popen(['dash', str(ROOT / 'bin/webtorrent'), *map(str, args)],
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                               start_new_session=True, env=env)
    try:
        stdout, stderr = process.communicate(timeout=30)
    except subprocess.TimeoutExpired:
        os.killpg(process.pid, signal.SIGKILL)
        stdout, stderr = process.communicate()
        raise AssertionError((args, stderr.decode(errors='replace')))
    result = subprocess.CompletedProcess(args, process.returncode, stdout, stderr)
    assert not list(pathlib.Path(scratch.name).iterdir()), 'temp files leaked'
    scratch.cleanup()
    assert (result.returncode == 0) == ok, result.stderr.decode(errors='replace')
    return result

