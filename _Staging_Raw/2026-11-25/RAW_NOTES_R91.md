# RAW_NOTES_R91 · 来源表（2026-11-25 第 4 轮）

## 1 通道状态（本轮关键外部约束）

| 通道 | 状态 | 实测 |
|---|---|---|
| `api.github.com` core | **耗尽 60/60** | 强制命令 3 仓（meta+tree+contents 回退）用尽；reset 需 ~39 min |
| `api.github.com` search | 可用（10/min） | 16 次逐词查询 + 5 次密度查询，遇 403 后节流 |
| `api.github.com` search/code | **401 Requires authentication** | 匿名不可用 → 阴性对照未复跑，如实标注 |
| `raw.githubusercontent.com` | **不可达（HTTP 000 / 15s 零字节）** | 这是工具"半瘫"根因 |
| `codeload.github.com` / `github.com` | **可用（~1.4s/包）** | 本轮唯一有效取件通道，零 API 配额 |

## 2 强制命令扫描仓（3）

| 仓 | API SPDX | 文件 | 出料 | 处置 |
|---|---|---|---|---|
| OttoMeister/Siemens-Tia-Portal-PID-Controller | WTFPL | 8/8 | 1（`VAR_INPUT`） | 标 dropped（正则误捕） |
| RWTH-EBC/AixOCAT | MIT | 12/12 | 1（`E_SMStatus`） | 与 root 已有行重名，未入队列 |
| NathanLi/iOSCategoryPropertyDynamicSupport | None | 0 | 0 | 无证零下载 |

## 3 codeload 直取仓（6，全部正文核验）

| 仓 | commit | 正文许可 | ST | 签名 | 入队 |
|---|---|---|---|---|---|
| simatic-ax/LAxisCtrl | 8021419eb4da5c39c8e00c3ded7a4a48b6470e76 | MIT | 57 | 42 | 9 |
| pcdshub/lcls-twincat-general | 071073654b7b9118ea7882df0070901093ffb7d0 | BSD-3-Clause | 69 | 32 | 6 |
| ThorstenBrach/SRCI_CLIENT_PLC | 906d87a5fbbd554a665549e6bb18b37698138682 | MIT | 988 | 985 | 4 |
| FREEZONEX/ia2 | 518555a8260f5cd2daceb400b82562a8136e1826 | Apache-2.0 | 63 | 45 | 0（全垃圾名） |
| pcdshub/lcls-twincat-vacuum-sim | 4aedf3c3ce1610939e66dc7c889b8aa762fcd615 | BSD-3-Clause | 48 | 0 | 0 |
| menes97/ayran-mini-fabrika | b2bc4a510b8a8f9b5f43377877685be84295961c | MIT | 15 | 30 | 0（全垃圾名） |

> 所有 tar.gz + 解包目录已删除（`r91_*` / `r91b_*` 临时目录核验不存在）。

## 4 四族逐词原始计数（repo search，非 code search）

```
A grate cooler=156  clinker cooler=60  preheater=7422  rotary kiln=248
B freeze dry=32725  lyophiliz=12       sublimation=2259 vacuum drying=8094
C vulcaniz=164      curing press=5752  tyre=28688      tire=91463
D jigger=355        overflow dyeing=825 merceriz=2     bleaching=16005
```

判定：四族真空（第 10 次实证）。B 族 `lyophiliz` 命中 2 条主题相关件，均无 LICENSE → 拒收；A 族 `rotary kiln` 命中 `Saur0o0n/PIDKiln`（GPL-2.0）→ 红区零代码。

## 5 未解问题

1. 无 PAT 时无法做 code search 口径的四族/阴性对照 → 建议向总监申请只读 PAT（仅 search scope），否则每轮四族结论只能到 repo search 粒度。
2. root 与 `<date>/candidate_queue.jsonl` 分叉（251 vs 236），需固化 canonical 路径。
