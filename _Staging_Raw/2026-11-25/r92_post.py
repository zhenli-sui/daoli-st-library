# -*- coding: utf-8 -*-
import io

p = r'C:\Library\_Staging_Raw\2026-11-25\BATTLE_REPORT_R92.md'
s = io.open(p, encoding='utf-8').read()

old = ('- 返修复裁（第 2 次召唤，7 件）：**该席超 35′ 未返回，本轮未拿到正式复裁结论**。'
       '主控对 7 件做了 l2_check 回归（7/7 PASS）与算式手算复核（CIP 1.923 L / 纯冰晶石 0.0% / 充氧 9 mg/L），'
       '**标注为「回归确认，非正式裁决」**；若复裁判 FAIL，R93 首件撤回对应件。')
new = ('- **返修复裁（第 2 次召唤，4′38″）：7/7 L2 PASS**；首裁 3 条 BLOCK 算式全部证伪成立。')
new += '\n- 复裁又抓出**本轮修复自身引入的 2 处新缺陷**（都已修并回归 PASS）：'
new += '\n  - 件 2 `FC_DL_YeastPitchRateCalc`：量纲修好了，但缺省 `fPitchRate := 10.0` 是行业的 10 倍，缺省组态算出 **2400 kg** 酵母泥（正常 240 kg）→ 缺省改 1.0，复算 240.0 kg ✓'
new += '\n  - 件 7 `FB_DL_PotlineAnodeChangeSeq`：① 码位冲突，`9324` 同时表示「新极就位超时」与「新极未导通」、`9326` 同时表示「覆盖超时」与「非法相位兜底」→ 两处相超时统一归 `9323`；② 我上一轮只给 APPROACH 补了撤使能，另 **7 相仍缺**（COVER 缺时铺料执行器可持续 ON）→ 七相全部补齐'
new += '\n- 另修两处 MINOR：件 6 缺省风量 1.2→**1.71**（落 8.98 mg/L，原 1.2 只得 6.30 不在窗内）、件 3 头注释 CR 基准口径。'
new += '\n- ★ 教训（比 BLOCK 本身更重要）：**修复动作本身会引入新缺陷**——本轮 2 处都是「修对主项、漏次项」。返修复裁不可省，且必须查「同族遗漏」而非只看被报的那一处。'
s = s.replace(old, new)

# 第 4 节补一句复裁后状态
s = s.replace('- 本轮拒收 **0**，为近三轮第 2 次零拒收。',
              '- 本轮拒收 **0**，为近三轮第 2 次零拒收。\n'
              '- 复裁后终态：**40/40 可入库**（5 件直接过 + 2 件补修后过 + 33 件首裁即过）。')

io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('BR updated, lines =', len(s.splitlines()))

# ---------- 自动化记忆补记 ----------
mp = r'C:\Users\Administrator\WorkBuddy\automation-2026-11-14-18-48-07\.workbuddy\memory\automations\cadea64f-4861-4409-accc-c5e37155a8b6\memory.md'
add = ('- **复裁补记（14:35 到达，4′38″）**：7/7 L2 PASS；首裁 3 条 BLOCK 算式全部证伪。但复裁抓出**我修复时引入的 2 处新缺陷**：'
       '① 件2 量纲修对但缺省 `fPitchRate=10.0` 高 10×（2400 kg vs 240 kg）→ 改 1.0；'
       '② 件7 码位 `9324`/`9326` 各被两义占用 + 撤使能只补了 APPROACH、另 7 相仍缺（COVER 铺料可长通）→ 码位统一归 9323、七相全补。'
       '另件6 缺省 1.2→1.71（原只得 6.30 mg/L 不在 8~10 窗）。全部已改并 5/5 回归 PASS，**终态 40/40 可入库**。'
       '**通用教训：修复动作本身会引入新缺陷，返修复裁必须查「同族遗漏」而非只看被报那一处**（已入 PLC R733 族）。\n')
io.open(mp, 'a', encoding='utf-8', newline='\n').write(add)

# ---------- 进化账本补 2 条 ----------
ep = r'C:\Library\_EXPERT_EVOLUTION\PLC_EXPERT_EVOLUTION.md'
io.open(ep, 'a', encoding='utf-8', newline='\n').write(
    '- [R747] 修复 | 修量纲时只改公式、未改缺省入参（接种率 10 倍于行业） | 修系数错必须连缺省组态一起复算，缺省即一次真实调用 | R747\n'
    '- [R748] 修复 | 补安全出口只补了被点名的 1 相，同族另 7 相遗漏 | 缺陷报点后立即做「同族扩散扫描」，按相/按分支逐个数 | R748\n')
print('EVO +2 (R747-R748)')
