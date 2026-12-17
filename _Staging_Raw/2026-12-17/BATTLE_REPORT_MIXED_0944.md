独立语义净增 +300（A 开源 0 / B C2ST 0 / C 虚拟场景 +225 / D AUTHOR +75 / 存量 0）
T2+ 占比 97.2%（T3 2 ｜ T2 97,443）
桶增量 B1+157 B2+13 B3+36 B4+22 B5+15 B6+57 B7+0 B8+0
死链 0 ｜ 重复 新增 0 组（历史 397 组 / 虚增 624 未变）｜ 三方对账 OK（registry 100,924 ≡ 可读 100,924；独立语义 100,300）
班次 3 班 ｜ 累计 300 件 ｜ 单班均耗 0.64 min（v6 连续跑班，终止条件① 累计≥300）

## 口径对账（unit_audit 实测）
- 开工：registry 100,624 ｜ 独立语义 100,000 ｜ 死链 0 ｜ T3 2 / T2 97,143 / T1 1,671 / T0 1,808
- 收尾：registry 100,924 ｜ 独立语义 100,300 ｜ 死链 0 ｜ T3 2 / T2 97,443 / T1 1,671 / T0 1,808
- 四路径（three_path_stat，开工→收尾）：A 2,307→2,307 ｜ B 129→129 ｜ C 89,179→89,404（+225）｜ D 8,994→9,069（+75）

## 分班记账（每班独立过闸、独立登记）
- 班1：C 75 / D 25 ｜ 闸 100/100 ｜ 换序 8/8 ｜ 负向 4/4 ｜ worst rel 4.9e-08 ｜ aux 100 项 0 越界 ｜ 同族主值 dup 0 ｜ 登记 +100 skip 0 ｜ 耗时 40.3s
- 班2：C 75 / D 25 ｜ 闸 100/100 ｜ 换序 8/8 ｜ 负向 4/4 ｜ worst rel 2.1e-07 ｜ aux 100 项 0 越界 ｜ 同族主值 dup 0 ｜ 登记 +100 skip 0 ｜ 耗时 37.3s
- 班3：C 75 / D 25 ｜ 闸 100/100 ｜ 换序 8/8 ｜ 负向 4/4 ｜ worst rel 8.5e-09 ｜ aux 100 项 0 越界 ｜ 同族主值 dup 0 ｜ 登记 +100 skip 0 ｜ 耗时 37.1s

## 四路径明细
- C（+225）：`_r286_survC.json`（_r285_pool 余 505 + _r257_survC 余 3,411 → 三层撞名闸命中 77 → 幸存 3,839），每班取 75；14 行业域/设备工况轮转，每件=具体设备+工况+可复算公式/判据，双实现+aux 回代。
- D（+75）：`_r286_dcat.py` 新增 8 族 × 20 协议语境 = 160 候选，三层撞名闸 0 命中全幸存，每班取 25。
  8 新族：MotorThermalTauMin(B2) / PumpCavitationNpshMarginM(B2) / PidDerivGainPerSec(B3) / SafetyReactionChainMs(B3) /
          CanFrameLoadPct(B4) / DiagProofTestIntervalH(B5) / HydRodRetractForceKn(B6) / VfdDcBusRipplePct(B6)。
  新族默认向量自检：令温升比 0.6→τ=32.74 min；NPSH 裕度 10.21 m；Kd=1.0 s；安全链 85 ms；CAN 负载 30.72%；检验周期 8,000 h；回程推力 86.26 kN；母线纹波 10.10%。
- A（0）：`_oss_cache` 0 仓，无行业专用仓可采，按规则报 0 不凑数。
- B（0）：C2ST 台账 ready 22 项主题均已在库、无本地可编译源，0 命中域。

## 质量闸（逐件）
- 逐件 `plc --check _tools\rusty\iec_std_stub.st <绝对路径>`，stdout+stderr 同读并剥 ANSI；PASS=rc0 且无 `error[` 且 >400 B；单进程串行（无并行编译）。
- 换序复测 3 班×8 件 = 24/24 一致；负向对照 3 班×4 件（E048 / E007 / E004 / E006，错误走 stderr 已同读）12/12 按预期判错；全 PASS 未出现换序不一致。
- 数值回代：验收向量由脚本计算后写入头注释（非手写），worst rel 2.1e-07；aux 300 项 0 越界；同族主值重复 0 件。
- 依赖闭包：300 件均为单文件 FC，仅依赖 IEC 61131-3 标准函数（ABS/SQRT/LN/EXP/EXPT/MIN/MAX/LIMIT），无跨件依赖，单文件编译即闭包。
- 撞名三层闸：L1 key 全等 / L2-L2b 去前缀与子串 / L3 tags 交集≥2 全表比对，本轮 0 命中；登记 `dl_register.py` 二次查重 skip 0。
- 写盘前 registry 备份：`INDEX_REGISTRY.bak_preR286s01.json` / `s02` / `s03`（目标路径均为新文件，无旧件覆盖）。

## 抗停摆 / 并发
- 09:16 首跑护栏 rc=2：锁 08:40 写入、09:14 刷新，pid 1160 正跑 unit_audit、今日已有 `bak_preR285.json` → 判并发活跃班（非僵尸），让行等待；R285 于 09:26 收尾解锁，重跑 `--pre --write-lock MIXED --target 100` rc=0。
- 磁盘可用 5.55 GB（>1.2 GB 未节流）；未遇 429；单次运行 <90 分钟；累计净增 300 触发终止条件①。
- 收尾顺序：战报 → AUTHOR_LOG → 飞书群单发（bot）+ user 回读一次 → `round_guard --post` 解锁并核 `.round.lock` 不存在 → 记忆 → Git REST 定点推。
