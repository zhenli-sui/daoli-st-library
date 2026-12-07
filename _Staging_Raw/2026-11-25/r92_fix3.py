# -*- coding: utf-8 -*-
import io, re, json

LIB = r'C:\Library'

# ================= CHANGELOG 修正 =================
p = LIB + r'\CHANGELOG.md'
s = io.open(p, encoding='utf-8').read()
mark = '## [v2.83.0] - 2026-11-25 (R92)'
i = s.find(mark)
if i < 0:
    print('CHANGELOG: R92 块未找到（可能已被处理）')
else:
    block = s[i:]
    s = s[:i].rstrip() + '\n'
    block = block.replace('## [v2.83.0] - 2026-11-25 (R92)',
                          '## [v2.84.0] — 2026-11-25 · R92 冲刺轮（当日第 5 轮）')
    block = block.replace('### Added\n- 新增 ', '### Added\n- **' ).replace(' 个组件（复杂', ' 个组件入库**（复杂')
    # 版本 + 插入到 R91 之前（保持倒序）
    anchor = '## [v2.83.0] — 2026-11-25 · R91'
    j = s.find(anchor)
    if j > 0:
        s = s[:j] + block.rstrip() + '\n\n' + s[j:]
    else:
        s = s + '\n' + block
    io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
    print('CHANGELOG: R92 块已改为 v2.84.0 并前插')

# ================= README 修复 =================
p = LIB + r'\README.md'
s = io.open(p, encoding='utf-8').read()

broken = ('[![Total Components: 1962 / 10,000\n'
          '[![Level 0](https://img.shields.io/badge/Level%200%20DL--Base-196%20open-success)\n'
          '\n'
          '**Total Components: 1962 / 10,000**](DL_Base/VERSION.md)\n')
fixed = ('[![Total Components](https://img.shields.io/badge/Total%20Components-1962%20%2F%2010%2C000-blue)](CHANGELOG.md)\n'
         '[![Level 0](https://img.shields.io/badge/Level%200%20DL--Base-196%20open-success)](DL_Base/VERSION.md)\n')
if broken in s:
    s = s.replace(broken, fixed)
    print('README: 徽章块已复原')
else:
    # 兜底：逐行修
    s = s.replace('[![Total Components: 1962 / 10,000',
                  '[![Total Components](https://img.shields.io/badge/Total%20Components-1962%20%2F%2010%2C000-blue)](CHANGELOG.md)')
    s = s.replace('**Total Components: 1962 / 10,000**](DL_Base/VERSION.md)', '')
    print('README: 走兜底修法')

# 摘要行更新
s = re.sub(r'> \*\*Total Components: 1,922 / 10,000 \(19\.22%\)\*\*.*?\n',
           '> **Total Components: 1,962 / 10,000 (19.62%)** ｜ **Phase 2: 常态节奏 10~20 件/轮（R60 起按 R249/R193/R362 动态下调）** ｜ '
           '**Version: v2.84.0** ｜ **SFT 语料: 2001 条** ｜ **全库约 326,155 行（磁盘 .st 实测口径）**\n',
           s, count=1)

# 追加 R92 摘要（放在 R91 条目之后）
r92 = ("> **R92（2026-11-25 第 5 轮 · 冲刺）**：**40 件入册（复杂 4 + 简单 36，4 族×10 件模板派生，零拒收）**——"
       "AGV/AMR 移动底盘运动学族 10（麦轮正逆解/差速里程计/纯追踪曲率/Stanley 转角/阿克曼内外轮/滑移率/曲率限速/充电桩对准 + AgvPathTrackSeq C4，"
       "DL_Motion 补最薄子库 171→181）·铝电解 potline 族 10（分子比/氧化铝下料/效应能耗/槽电压分解/电流效率/过热度/铝水平/母线分流/打壳能耗 + AnodeChangeSeq C5）·"
       "玻璃纤维拉丝族 10（漏板分区温度/孔口流量/纤维直径/排线节距/上胶率/丝束张力/功率平衡/冷却风量/丝饼含水 + BushingDrawStartSeq C4）·"
       "啤酒酿造族 10（糖化热量/麦汁充氧/煮沸蒸发/发酵度/酵母接种/双乙酰还原/桶装背压/CIP 碱浓/冷负荷 + BrewFermentTempRampSeq C4）；"
       "总库 1,922→**1,962**，v2.84.0，SFT **2001**。**L2 闸：40/40 PASS = 100%，零 FAIL 零 EXEMPT（连续第 15 轮）**，串行 jobs=1 共 13 s（0.33 s/件），"
       "负向对照 **5/5** 全命中；跨文件 ENUM 新增 4 个零重名（旧账 11 处仍未清）。审校全量 40 件：**BLOCK 3（全为量纲/系数错：补碱 1/100、酵母接种 1/1000、"
       "过剩 AlF3 基准 CR=2 应为 3，主控复核 3/3 成立、误判率 0%）** / MAJOR 10 / MINOR 12，三道去重判重 0。修复件 0（非当日首轮，配额归零）。"
       "开源队列 236→**251 行**（绿 191/黄 60/红 0），四族逐词实测 0 命中，溯源 0/40 如实申报。\n")
if 'R92（2026-11-25 第 5 轮' not in s:
    j = s.find('> **R91（2026-11-25 第 4 轮')
    if j > 0:
        k = s.find('\n', j) + 1
        s = s[:k] + r92 + s[k:]
    else:
        s = s.rstrip() + '\n\n' + r92
    print('README: R92 摘要已插入')

io.open(p, 'w', encoding='utf-8', newline='\n').write(s)

# 校验
s2 = io.open(p, encoding='utf-8').read()
print('README lines:', len(s2.splitlines()))
print('badge ok:', 'Total%20Components-1962%20%2F%2010%2C000' in s2)
print('summary ok:', '1,962 / 10,000 (19.62%)' in s2)
print('R92 para ok:', 'R92（2026-11-25 第 5 轮' in s2)
