import json, subprocess, sys

p = r'C:/Library/_Staging_Raw/2026-12-01/Feishu_R103.md'
text = open(p, encoding='utf-8').read()
payload = json.dumps({"text": text}, ensure_ascii=False)
r = subprocess.run(['lark-cli', 'im', '+messages-send',
                    '--chat-id', 'oc_b6dc42f025f2c6850b550e12f21c5526',
                    '--as', 'bot',
                    '--msg-type', 'text',
                    '--content', payload],
                   capture_output=True, text=True, encoding='utf-8', errors='ignore')
print('rc', r.returncode)
print((r.stdout or '')[-800:])
print((r.stderr or '')[-400:])
