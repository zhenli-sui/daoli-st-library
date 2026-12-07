# RAW_NOTES_R94 — 开源采集笔记（2026-11-25 第 7 轮）

## 1. 实际执行命令（全部真跑，EXIT=0）

```bash
# ① 强制命令（search 模式）
python C:\Library\_tools\oss_harvest.py --search --max-repos 3 --max-files-per-repo 12
#    → 9 查询，repositories 接口 8/9 可用，1 条 422（org:PLCnext-Community）
#    → 3 仓：OttoMeister WTFPL / RWTH-EBC/AixOCAT MIT / NathanLi 无证 0 ST
#    → 直写 2 行（VAR_INPUT 正则误捕 + E_SMStatus 与存量重名）

# ② 点名三仓定向（简报给名）
python _tools/oss_harvest.py --repo PLCnext-Store/plcnext-technology-samples --max-files 12
python _tools/oss_harvest.py --repo PhoenixContact/PLCnext-Examples  --max-files 12
python _tools/oss_harvest.py --repo OSCAT/OSCAT --max-files 12
#    → 三仓 meta=null，实测 curl http_code=404（仓名不存在，第 2 次点名仓全灭）

# ③ 自主发现后定向（search/repositories 200）
python _tools/oss_harvest.py --repo fisothemes/TwinCat-Dynamic-Collections --max-files 12
#    → MIT 绿，20 文件全取，candidates=6（全部 TYPE 桩，签名空）
python _tools/oss_harvest.py --repo Aliazzzz/Applied-Design-Patterns-in-CODESYS-V3 --max-files 10
#    → Unlicense 绿，ST 族文件 0
python _tools/oss_harvest.py --repo stefandreyer/CODESYS-MQTT --max-files 8
#    → MIT 绿，ST 族文件 0（工程为二进制 .project/.library）

# ④ codeload 免配额整包探测（raw 瘫痪后唯一有效通道）
codeload + tarfile 扫描：
  MichielVanwelsenaere/HomeAutomation.CoDeSys3 (MIT 150★) 27.7MB → ST 族 1（tools 脚本，非 POU）
  Roald87/TwincatTutorials (MIT 52★) 8.7MB → ST 族 45，FB/FC 签名仅 1（CheckPointer）
  tkucic/brOscatLib (API=MIT 23★) 0.48MB → ST 族 1813，样本 40 文件出 43 签名（OSCAT 派生，判黄）
```

## 2. 许可证分级结论

| 仓 | API spdx | 判定 | 依据 |
|---|---|---|---|
| RWTH-EBC/AixOCAT | MIT | 绿 | 已存量重复（E_SMStatus 重名） |
| fisothemes/TwinCat-Dynamic-Collections | MIT | 绿 | 6 条全 TYPE 桩，签名空 → 质量门拒收 |
| Aliazzzz/Applied-Design-Patterns-in-CODESYS-V3 | Unlicense | 绿 | ST 族 0 文件 |
| stefandreyer/CODESYS-MQTT | MIT | 绿 | ST 族 0 文件 |
| OttoMeister/Siemens-Tia-Portal-PID-Controller | WTFPL | 黄 | 只借语义（采样周期依赖 OB1） |
| tkucic/brOscatLib | MIT（声明） | **黄（降级）** | 仓名 Oscat + 文件集 ACOSH/ACOTH/AIN/AGDF/ALARM_2 与 OSCAT BASIC 同名同构 → **MIT 洗白风险，仅借语义** |
| PLCnext-Store / PhoenixContact/PLCnext-Examples / OSCAT/OSCAT | — | 不存在 | http 404 |

## 3. 质量门拒收明细（本轮 8 行全部不进根队列）

| name | tier | 拒因 |
|---|---|---|
| VAR_INPUT | yellow | SIG 正则误捕（工具缺陷第 8 次），非真实标识符 |
| E_SMStatus | green | 与根队列/registry 重名（AixOCAT 示例件） |
| ST_HASHSET_BUCKET_NODE / ST_ORDERED_HASHSET_BUCKET_NODE / ST_MAP_ENTRY | green | TYPE 桩，signature 空，无具体 defense_gap |
| E_COMPARISON | green | 同上 |
| EXTENDS ×2 | green | 解析残片（父类声明被当 TYPE 名），同名重复 |

判定：**0 条达到可生产性门槛**（无具体 defense_gaps ＝ 无增量价值）→ 根队列 289 行未动，双写副本不回灌。

## 4. 通道实测（不假设，逐条打点）

- `api.github.com/repos/*`：**404** ×3（点名仓），其余 200
- `api.github.com/search/repositories`：200（10 次/分），`org:PLCnext-Community` **422 第 10 次**
- `search/code`：匿名 **401**（未使用任何 token，`.gh_token` 未接触）
- `raw.githubusercontent.com`：**http=000 零字节（第 4 轮复现瘫痪）** → 脚本回落 contents API，**每文件 1 次 core 配额**
- core 配额：60 → **3**（一轮脚本 20 文件即吃掉 20+）
- `codeload.github.com`：200，**零配额**，45MB/仓可取

## 5. 本轮真实瓶颈（给总监的归因）

1. 脚本 raw 失效 → contents 回落 → 单轮配额只够 1.5 个仓，`--max-files 12` 实际把配额打穿。
2. 点名仓 404（R93 也是），任务书示例仓名不可信，需以 search/repositories 自主发现为准。
3. 绿区松散 ST 仓在 R93 已被 FisoThemes 四库吃干（+30 条），同类余量接近 0；剩余绿区仓多为二进制 .project/.library 工程。
