# -*- coding: utf-8 -*-
import io, re
p = r'C:\Library\_Staging_Raw\2026-11-25\BATTLE_REPORT_R92.md'
s = io.open(p, encoding='utf-8').read()

# 族分布表 → 单行
s = re.sub(r'\| 族 \| 域 \| 件数 \|\n\|---\|---\|---\|\n(\| A \|[^\n]*\n)(\| B \|[^\n]*\n)(\| C \|[^\n]*\n)(\| D \|[^\n]*\n)',
           lambda m: '族 A ' + m.group(1).split('|')[2].strip() + ' 10 ｜ 族 B ' + m.group(2).split('|')[2].strip() +
           ' 10 ｜ 族 C ' + m.group(3).split('|')[2].strip() + ' 10 ｜ 族 D ' + m.group(4).split('|')[2].strip() + ' 10\n', s)

# 演进节两行合一
s = s.replace('- 五席各追加 ≤5 条，游标 R730 起共 18 条（见 `_EXPERT_EVOLUTION/`）。\n'
              '- 关键新规：R730（量纲错须代数值回代）、R731（每相必须有使能出口）、R732（每相独立超时）。',
              '- 五席共 20 条（R730-R746 + 复裁补 R747-R748）。关键新规：R730 量纲错须代值回代｜R731 每相须有使能出口｜R732 每相须独立超时｜R747 修系数错须连缺省组态复算｜R748 缺陷报点后做同族扩散扫描。')

# 风险节两行合一
s = s.replace('- 今日 198/300，剩 102 件需 3 轮；若跨零点，当日口径会再分叉（R87 前例）。\n'
              '- 量纲错系统性存在：三天累计 8 条系数/基准类 BLOCK，编码席「公式转代码」环节缺自检。',
              '- 今日 198/300 剩 102 件需 3 轮，跨零点会导致当日口径分叉（R87 前例）；量纲错系统存在，三天累计 8 条系数/基准类 BLOCK。')

io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('lines =', len(s.splitlines()))
