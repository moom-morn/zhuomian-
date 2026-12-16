"""Install or remove just the two local Mochi integrations on this Mac."""
import json
import sys
from pathlib import Path

home = Path.home()
config = home / '.codex/config.toml'
zshrc = home / '.zshrc'
folder = home / '.config/mochi-cat'
hook = folder / 'mochi.zsh'
source = Path(__file__).with_name('mochi.zsh').read_text()
block = '\n# 小橘 · 开发事件\n[[ ! -r "$HOME/.config/mochi-cat/mochi.zsh" ]] || source "$HOME/.config/mochi-cat/mochi.zsh"\n'
client = home / '.codex/computer-use/Codex Computer Use.app/Contents/SharedSupport/SkyComputerUseClient.app/Contents/MacOS/SkyComputerUseClient'
original = [str(client), 'turn-ended']
# Forward the original arguments without interpolating the payload into shell code.
command = '/usr/bin/notifyutil -z 0 -p local.desktop.MochiCat.codex >/dev/null 2>&1; exec "$@"'
relay = ['/bin/sh', '-c', command, 'mochi', *original]
old = 'notify = ' + json.dumps(original) + '\n'
new = 'notify = ' + json.dumps(relay) + '\n'
settings = config.read_text()
shell = zshrc.read_text()
if sys.argv[1:] == ['install']:
    if not client.is_file() or (old not in settings and new not in settings):
        sys.exit('Codex 通知配置已变化，保留原样。')
    folder.mkdir(mode=0o700, exist_ok=True)
    if hook.exists() and hook.read_text() != source:
        sys.exit('已存在不同版本的 zsh 文件，未覆盖。')
    hook.write_text(source)
    if block not in shell:
        with zshrc.open('a') as stream:
            stream.write(block)
    if old in settings:
        config.write_text(settings.replace(old, new, 1))
elif sys.argv[1:] == ['remove']:
    if new in settings:
        config.write_text(settings.replace(new, old, 1))
    if block in shell:
        zshrc.write_text(shell.replace(block, '', 1))
    if hook.exists() and hook.read_text() == source:
        hook.unlink()
else:
    sys.exit('Usage: python3 integrations.py install|remove')
