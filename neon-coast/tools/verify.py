"""Import the Godot project and stop on script/parse errors before export."""
import argparse
import pathlib
import subprocess
import sys

parser = argparse.ArgumentParser()
parser.add_argument('--godot', default='godot')
parser.add_argument('--log-file')
args = parser.parse_args()
root = pathlib.Path(__file__).resolve().parents[1]
command = [args.godot, '--headless', '--path', str(root), '--editor', '--import', '--quit']
if args.log_file:
    command += ['--log-file', args.log_file]

try:
    result = subprocess.run(command, capture_output=True, text=True, timeout=180)
except subprocess.TimeoutExpired as error:
    print(error.stdout or '')
    print(error.stderr or '', file=sys.stderr)
    print('Project import exceeded 180 seconds.', file=sys.stderr)
    sys.exit(1)

output = (result.stdout or '') + (result.stderr or '')
print(output)
fatal = any(word in output for word in ['SCRIPT ERROR:', 'Parse Error:'])
if result.returncode or fatal:
    sys.exit(result.returncode or 1)
print('Godot project import completed. Ready for platform export.')
