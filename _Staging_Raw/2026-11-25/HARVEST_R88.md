# HARVEST_R88 — 2026-11-25（开源供料席 · 无人值守）

## 1. 执行命令（原文，均真实执行）
```
cd C:/Library && python _tools/oss_harvest.py --search --max-repos 3 --max-files-per-repo 12
  -> EXIT=0；9 查询；org:PLCnext-Community 返 HTTP 422（R84/R86/R87 同坑，复现第 4 次）
  -> 3 仓 = OttoMeister/Siemens-Tia-Portal-PID-Controller(WTFPL) / RWTH-EBC/AixOCAT(MIT) / NathanLi(无证 0 ST)
  -> 直写 2 行：VAR_INPUT（垃圾名）、E_SMStatus（存量重名）—— 已标 dropped，未删行
curl -s "https://api.github.com/rate_limit"            # raw.githubusercontent.com 仍 000 不可达
curl -s -H "Authorization: Bearer <_tools/.gh_token>" ".../search/code?q=extension:TcPOU+<词>"   # 7 次定向检索
curl -sL "https://codeload.github.com/<repo>/tar.gz/refs/heads/<branch>"                          # 3 仓整包，零 REST 配额
python _tools/_r88_queue.py && python _tools/_r88_close.py
```

## 2. 扫描仓清单（9 判定 / 3 下载 / 3 有效出料）
| 仓 | API spdx | LICENSE 正文实测 | 判定 | ST | 入队 |
|---|---|---|---|---|---|
| ★eponce00/TcForge | MIT | **MIT License**（首行 + Copyright (c) 2026 Ernest Ponce） | 绿 | 150 | **7** |
| ★pcdshub/lcls-twincat-general | NOASSERTION | **BSD-3-Clause**（SLAC 三条款 + Enhancement 条款，LICENSE.md 全文本地核验） | 绿 | 69 | **4** |
| ★Beckhoff-USA-Community/SPT_V4_Samples | 0BSD | **BSD Zero Clause**（正文首行 + Copyright (c) 2022 Beckhoff Automation LLC） | 绿 | 72 | **1** |
| AbuShaqra/TC_PLC_Toolkit | AGPL-3.0 | 未拉取（红区铁律） | 红 | — | 0 |
| curtisburke-eng/6DOF-Tool_PLC-HMI | 无 | 仓库无 LICENSE | unknown 拒收 | — | 0 |
| QinSensor/ISO_10816Sample | 无 | 仓库无 LICENSE | unknown 拒收 | — | 0 |

**许可证实测口径**：三仓全部本地解包读 LICENSE 正文，不采信 API 字段。`lcls-twincat-general` 再次复现「API 判 NOASSERTION、正文实为 BSD-3」——R86 AGPL 事故的同型风险，本轮靠正文核验纠正为绿区而非误收。

## 3. 队列变动
- 备份：`2026-11-24/candidate_queue.jsonl.bak_R88`（209 行原样）
- 工作队列：`2026-11-25/candidate_queue.jsonl`
- 新增 **12** 条（全绿）｜标 dropped **2** 条（未删行）
- **终态 223 行 / 有效 221 条：绿 161 / 黄 60 / 红 0**（本轮前 209 / 绿 149 / 黄 60 / 红 0）
- 许可证构成：MIT 7 · BSD-3-Clause 4 · 0BSD 1｜`code_excerpt` 全部 null｜撞名 0/12（registry 1764 与队列双查）

## 4. 垂直族命中（如实计数）
| 族 | 检索式 | GitHub 命中 | 入队 |
|---|---|---|---|
| 齿轮几何与传动 | `extension:TcPOU gear` | 775 总，top 全为 SPT_V4_Samples 样本，**无齿轮几何实件** | 0（`FB_DL_HomeRoutine_CalibrationCam` 计传动相序支撑 1，非齿轮几何） |
| 珩磨/磨削表面精整 | `extension:TcPOU honing` | **0** | 0 |
| 氢能电解与燃料电池 | `extension:TcPOU electrolyzer` | **0** | 0 |
| 半导体薄膜沉积 | `extension:TcPOU sputter` | **0** | 0 |

**结论：四垂直族直接命中 0**，与前 6 轮一致，第 7 次实证。三条零命中检索式返回 `total_count: 0`（非"未检出"），是生态真空而非检索不力——垂直工艺公式族应走 clean-room 自研，不占采集配额。

## 5. 下一轮建议
1. `extension:TcPOU` 已是唯一有效口径（`extension:st` 命中 90% 为 Smalltalk `.pck.st` 噪声，R87 已实证），下轮固定用 TcPOU/TcDUT 双扩展名，勿再花配额试 `.st`。
2. 绿区富矿在「工程框架仓」而非「工艺仓」：TcForge（150 ST 单仓出 7 条，命中率 4.7%/文件）> lcls（69 ST 出 4 条）>> 样本仓（72 ST 出 1 条）。下轮优先找 `FUNCTION_BLOCK` + `INTERFACE` 的框架型仓。
3. `org:PLCnext-Community` 查询连续 4 轮 422，建议改用 `PLCnext-Community/<repo>` 直连元数据，或弃用 org 限定符。
