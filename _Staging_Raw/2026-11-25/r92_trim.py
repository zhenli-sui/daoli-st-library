# -*- coding: utf-8 -*-
import io, os

p = r'C:\Library\_Staging_Raw\2026-11-25\BATTLE_REPORT_R92.md'
s = io.open(p, encoding='utf-8').read()
s = s.replace('6. DL_Base 223 件偏薄，补 1 族×10\n7. 看板同步 `PUD2s8AwgtOg8otTa4Dyvl`（当日末轮）',
              '6. DL_Base 223 件偏薄补 1 族×10；看板同步 `PUD2s8AwgtOg8otTa4Dyvl`（当日末轮）')
s = s.replace("- 第二瓶颈：**开源采集 18′**（猎人独立跑，与编码并行故不占主链，但结果晚于闸裁）。\n",
              "- 第二瓶颈：开源采集 18′（与编码并行，不占主链，但结果晚于闸裁）。\n")
io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('BR lines:', len(s.splitlines()))
