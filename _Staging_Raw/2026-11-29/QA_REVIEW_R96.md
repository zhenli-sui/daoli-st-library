# QA_REVIEW_R96 · S5 质量审校官（dlf-inspector）

- 轮次：R96 ｜ 日期：2026-11-29 ｜ 审校对象：`GATE_R96.json` 中 `l2=pass 且 verdict=PASS` 的 **38 件**
- 不参与审校：`FC_DL_MsaLinearityCalc`、`FC_DL_BissFrameTimeCalc`（verdict=FAIL，已派 S6）
- 本席只审校，未修改任何 `.st` 文件
- 输入：`GATE_R96.json` / `r96_targets.json` / `INDEX_REGISTRY.json`(2081) / `_dedup_fingerprints.json`(1549)
- 规范来源：`daoli-qa-dedup.md` + `01-coding-standard.md`（R5/R14/R17/R19/R20/R21/R22/R23/R45/R68/R92/R101/R140/R145/R152/R153/R190/R275/FB32/FB33/FB50/FB51）

## 汇总

| 项 | 数 |
|---|---|
| 审校 | 38 |
| BLOCK | **0** |
| MAJOR | **5 件 / 6 处** |
| MINOR | **15 件 / 22 处**（其中 3 件与 MAJOR 同件） |
| 无缺陷 PASS | **21** |
| 拒收（去重） | **0**（1 件存疑放行，见 §4.4） |
| 去重拦截 | 道1 = 0 ｜ 道2 = 0 ｜ 道3 = 0 |

> 结论：L2 100% PASS 之下仍抓出 **5 件 MAJOR / 6 处**、15 件 MINOR / 22 处。MAJOR 全部集中在两条历史高发线——「使能门覆盖（R22）」（2 件：撤使能后后段超时块置虚假故障）与「整数边界/区间一致性饱和」（3 件：加法回绕致饱和反转、方向-区间缺闸致 livelock、非有限闸漏项致保护静默失效）。L4 是唯一防线，本轮的命中率再次证明这一点。

---

## 1 分件结论表

> 判定口径：BLOCK=编译阻断/安全侧；MAJOR=语义缺陷（行为与本件自身声明矛盾或保护静默失效）；MINOR=口径/注释/可达性瑕疵；PASS=无缺陷。

| # | 件名 | 判定 | 缺陷（行号证据 → 修法） |
|---|---|---|---|
| 1 | FC_DL_ImpedancePosCorrCalc | PASS | —（除零 L69 由 L55 `fKMin>0` + L62 下限替换双保险；出口 L70-74 双判 + L91 单点裁定） |
| 2 | FC_DL_ImpedanceParamCalc | MINOR | M1 `L77` 只对 `_fK` 做非有限复检，`_fC` 无独立双判；`_fC=+Inf` 仅靠 `L88 (_fC > fDampMax)` 夹取兜底（NaN 不可达）。修法：`L87` 后补 `_fC` 双判并回 0 + `eErr 0A02` |
| 3 | FC_DL_AdmittanceFilterStep | PASS | —（除法两处：`L86 fMass/fDtSec` 由 `L64` 闸、`L94 /_fDen` 由 `L88` 闸；`L101` 换算后虽未复检但 `L102/L106` 双向夹取兜底） |
| 4 | FC_DL_ContactDetectHystCalc | PASS | —（滞环方向 `L54 NOT(thrOn>thrOff)` 正确；计数 `L78` 32767 饱和；`bReset` L61 清状态+计数） |
| 5 | FC_DL_ContactStiffnessEstCalc | PASS | —（`L95 /_fDx` 由 `L86 ABS(dx)>=fMinDeltaX>0` 前置；拒算拍 `L88-92` 保持上拍值不污染） |
| 6 | FC_DL_ComplianceRampProfileCalc | MINOR | M1 `fInPosBand` 未进非有限闸（`L48-53` 只闸 6 个量），NaN 时 `L100` 判据恒假 → `bInPos` 恒 FALSE（安全侧退化，未污染 REAL 出口）。修法同 FB51-2 全量枚举。M2 头注释手算例 `L10` 「第 31 拍起输出 30.0 N」实为第 30 拍达 30 N、第 31 拍才置 `bClamped`（差 1 拍） |
| 7 | FC_DL_ComplianceOffsetLimitCalc | PASS | —（判据 `L74/L87` 取未夹原值；锁存解除 `L67-71` 可达；`L54/L62` 域失效亦锁存，方向正确） |
| 8 | **FC_DL_ImpedanceReversalGuardCalc** | **MAJOR** | **X1 `fRevThr` 未进非有限闸**：`L53-55` 双判只覆盖 `fForceNow/fForcePrev/fSlopePrev`，`L62-63` 仅判 `fRevThr <= 0.0`。`fRevThr = NaN` 时 `NaN<=0` 为 FALSE 静默过闸，`L95 ABS(_fDf) >= NaN` 恒 FALSE → **跳闸保护全程静默失效且 `bOk=TRUE`（失效方向错误，安全侧）**；`fRevThr=+Inf` 同型。修法：`L62` 加 `OR (fRevThr<>fRevThr) OR ((fRevThr-fRevThr)<>0.0)` |
| 9 | FC_DL_AssemblyTiltFromTorqueCalc | PASS | —（`bOverTilt` 预置 TRUE 走安全侧 `L48`；`L75-76` 换算后复检；`L86-91` 合成幅值非有限回 0） |
| 10 | **FB_DL_ComplianceInsertSeq** | **MAJOR** +2 MINOR | **X1 段 8 相外超时缺使能门**：`L182-190` 撤使能已把 `_ePhase` 置 Idle，`L192 IF tonPhase.Q` 仍以本拍 `L73` 求值的残留 Q 进入 `L193 CASE`，Idle 落 `L198 ELSE` → `_uCode:=16#0004_1315` + `L200 _bFault:=TRUE` → `L204` 迁故障相。**撤使能后的虚假「相外超时」故障锁存**，须复位才能再启。修法：`L192` 改 `IF tonPhase.Q AND bEnable THEN`。M1 `L182-190` 未清 `_nAttempt`，与 `L181` 注释「保持量全部回安全初值」不符（`L107` 启动沿会重清，无实际污染 → MINOR）。M2 `L217-224` 非有限兜底只写出口态 `bFault/uCode/ePhase`，未写 `_bFault/_uCode/_ePhase` → 故障仅存活 1 拍，次拍自行消失（FB33-1③ 故障码锁存违背），建议改锁存量 |
| 11 | FC_DL_MsaRepeatabilityCalc | PASS | — |
| 12 | FC_DL_MsaReproducibilityCalc | MINOR | M1 `L53 (fEv*fEv)/INT_TO_REAL(nAppraisers*nTrials)`：`nAppraisers*nTrials` 为 INT 乘法，两入参无上界闸（`L46` 仅判 `<1`），`nAppraisers=nTrials=200` 时乘积 40000 回绕为负 → 分母为负、结果静默错。修法：`L46` 增 `nAppraisers > 100 OR nTrials > 100` 组态闸 |
| 13 | FC_DL_MsaGrrRatioCalc | PASS | —（`L45 fTv<=0` 前置防除零；`L58-66` 占比非有限回 0 + 返回 0；数值链见 §3 自洽验证） |
| 14 | FC_DL_MsaPartVariationCalc | PASS | —（`L52-61` 索引先算后夹、编译期常量 0/9；`L62` 取表前已夹界，R17 合规） |
| 15 | FC_DL_MsaTotalVariationCalc | PASS | — |
| 16 | FC_DL_MsaNdcCalc | MINOR | M1 `L55-61`：`fNdcMax` 只判 `>0`（`L43`），未与目标类型 `INT` 可表范围挂钩；`fNdcMax=1e30` 时 `L61 REAL_TO_INT(TRUNC(1e30))` 溢出（R63 饱和硬限可表性反算缺失）。修法：`L43` 增 `fNdcMax <= 32767`（或常量 `N_NDC_MAX : INT := 32767`） |
| 17 | FC_DL_MsaBiasCalc | PASS | —（`L59` 分母 `SQRT(nSample)>=1` + `L52 nSample>=1`；`L61-70` 三量双判回 0） |
| 18 | FC_DL_MsaStabilityChk | PASS | —（`L50-52` 组数夹到 10、循环 `L66` 上界 `nUse-1`；`L72` 严格大于判据，10.06=UCL 不计越限，与头注释 `L11` 一致） |
| 19 | **FB_DL_MsaGrrStudySeq** | **MAJOR** +3 MINOR | **X1 两窗超时缺使能门**：`L174-181` 撤使能置 Idle 后，`L183 IF tonSample.Q` → `_uCode:=1402`+`_bFault:=TRUE`；`L188 IF tonPhase.Q` → 14xx 分支落 `L195 ELSE` → `_uCode:=1414`。**撤使能后虚假「漏采/相外超时」故障锁存**。修法：`L183/L188` 均加 `AND bEnable`。M1 `L174-181` 未清 `_nPart/_nAppr/_nTrial`，与 `L173` 注释「三层计数与请求全部回安全初值」不符（`L104-106` 启动沿重清 → MINOR）。M2 `L161-163` `_nPlan` 累加无饱和闸，`nPartCnt > 3640` 时 INT 回绕（与 `_nCollect L123` 已饱和形成族内口径分裂）。M3 `L113-118` eMsaPart/eMsaAppr 无条件直通（无「就位确认」引脚），`L190/L192` 的 1411/1412 码结构性不可达，且 `L113` 注释「确认当前件就位后转」与实现不符 |
| 20 | FC_DL_OneHotEncodeWord | PASS | —（`L46 SHL(wTmp, nBitIdx)`，`nBitIdx<16` 由 `L40` 保证；`L34/L40` 越域独立码位） |
| 21 | FC_DL_OneHotDecodeWord | PASS | —（`L50-58` 16 次封顶无死循环；`L60/67/75` 零热/多热/越宽三分支独立码位，R190 合规） |
| 22 | FC_DL_OneHotMultiChk | MINOR | M1 `L54` 只判 `nExpect > 16`，码 0A03 声称语义为「期望数与**域容量**矛盾」（`L11`），未与 `popcount(wMask)` 比对 → 域容量 < nExpect 的永假配置不报码。修法：`L54` 增 `OR (nExpect > <掩码域容量>)`，或删该码改注释 |
| 23 | **FC_DL_BinaryToThermometerWord** | **MAJOR** | **X1 整数加法回绕致饱和语义反转**：`L56 nOn := nIdx + 1`（无上界保护）→ `nIdx = 32767`（INT 上界，接口不禁止）时 `nOn = -32768`，`L57 (nOn > nWidth)` 为 FALSE 不饱和，`L62 nOnBits = -32768`，`L66-71` 循环条件 `nI < nOn` 恒假 → **输出 `16#0000` 且 `bOk=TRUE`**，与本件 `L55` 声明的「越宽饱和」方向相反（应为 `16#00FF`/`16#FFFF` 全 1）。修法：`L56` 前先判 `IF nIdx >= nWidth THEN nOn := nWidth; bSat := TRUE ELSE nOn := nIdx + 1 END_IF`（R55 整数边界双向显式） |
| 24 | FC_DL_ThermometerToBinaryWord | MINOR | M1 `L54 FOR nI := 0 TO 15` 循环域与 `nWidth` 脱钩：`nWidth=4` 且 bit4..15 有置位时域外位计入 `nTot/nIdx`，输出序号可 `>= nWidth` 且 `bOk=TRUE`（同族 `FC_DL_OneHotDecodeWord L75` 对越宽位置位有 0904 闸 → 族内口径分裂）。修法：循环上界改 `(nWidth-1)` 或补越宽位闸 |
| 25 | FC_DL_ThermometerMonoChk | MINOR | M1 同型：`L57` 与 `L66` 两趟循环均写死 `0 TO 15`，`nWidth<16` 时域外位置位被计入 `nTot` → 期望位图 `L71 (nI < nTot)` 错位，非单调码误报。修法同 #24 |
| 26 | FC_DL_OneHotStairPairCalc | PASS | —（`L47-53` 单热判定、`L71-79` 双掩码构造；`16#000F/16#FFF8` 回代吻合） |
| 27 | FC_DL_OneHotStepShift | MINOR | M1 头注释错误码表 `L11` 只列 0F01/0F02，正文 `L93` 另用 `16#0001_0F03` 边界饱和信息码 → 码表与实现不一致（R28 §5.9）。修法：`L11` 补 `0F03 边界饱和(信息级)` |
| 28 | FC_DL_BitDensityCalc | MINOR | M1 `L49-54` popcount 未按 `nWidth` 掩蔽：`wWord=16#FFFF, nWidth=8` 时密度 `2.0`，`L59 (_fDen2>1.0)` 兜底 → 报 **1002「密度非有限」误报**（该输入合法，应得 1.0）。修法：`L50` 判据加 `nI < nWidth`。M2 内联重实现 popcount，库内已有 `FC_DL_BitCount`/`FC_DL_BitCountOnes` 内核（R140 委托优先） |
| 29 | **FB_DL_OneHotSelectorSeq** | **MAJOR** +2 MINOR | **X1 缺「方向-区间一致性」闸**：`L85-94` 组态闸只判 `start/end ∈ [0,nWidth-1]` 与 `start≠end`，未判 `bDirUp` 与区间次序一致。`nStartBit=7, nEndBit=2, bDirUp=TRUE, bWrap=TRUE` 时：`L122 _nIdx→8` → `L126 (8 > nEndBit=2)` 成立 → `L128 _nIdx := nStartBit=7` → 回 Dwell → 再 Step → **7/8 间无限振荡，`_nStep` 永不累加、`bDone` 永不置位、不报故障**（组态合法但无进展）。**X2 出口位号上限用常量而非 nWidth**：`L161 (_nIdx <= N_WIDTH_MAX-1)` 即 ≤15，对 `nWidth=8` 的振荡位号 8 放行 → `L162` 送出 `16#0100`，**越出配置位宽的独热字外送**。修法：`L85` 增 `OR (bDirUp AND (nStartBit >= nEndBit)) OR (NOT bDirUp AND (nStartBit <= nEndBit))`；`L161` 改 `<= (nWidth-1)`。M1 `L167-174` 未清 `_nIdx`，空闲相 `nBitIdx` 出口残留旧位号。M2 `L140 _nStep := _nStep + 1` 无饱和，500 ms/步下约 4.5 h 后回绕为负 |
| 30 | FC_DL_SsiFrameParityCalc | PASS | —（`L52-59` 仅在 `uI < uBits` 内计数，域外位不参与；`L63/65` MOD 2 判偶/奇，回代 0x5→0、0x7→1、奇校验 0x7→0 全对） |
| 31 | FC_DL_SsiFrameAssemble | MINOR | M1 头注释手算例 `L7`：`16#1234` 作 12 位字段错误（bit12=0x1000 已越 12 位），`L69` 实判 `bOverflow` 并返 0（码 0903），注释却称「掩蔽后 `16#0234`」，与实现矛盾。修法：例值改 `16#0234`（拼帧 `0x5234` 已正确，见 §3） |
| 32 | FC_DL_SsiPosFieldExtract | PASS | —（`L37/42/47` 三闸使 `uStartBit<=31`、`uStartBit+uLen<=32`，`L62 SHR` 与 `L55-60` 掩码结构性 <32） |
| 33 | FC_DL_SsiBitLenValidChk | PASS | —（`L60-69` 纠偏先压状态位、`L62-65` 处理 `nDataC>32` 负值分支；`L73 DINT_TO_UINT` 前已夹至 ≤32） |
| 34 | FC_DL_SsiPosJumpChk | MINOR | M1 `L47-48` 判据顺序错：先 `diPer := DWORD_TO_DINT(udCountsPerRev)` 再判 `diPer > DI_PER_REV_MAX`；`udCountsPerRev >= 16#8000_0000` 时转换为负值，判据恒假 → `L64 diHalf` 为负、`L66/68` 归一方向错，增量静默错（R151「实数转整数前先域钳制」的整数同型）。修法：`L47` 前后顺序对调，先按 DWORD 比 `16#7FFF_FFFF` |
| 35 | FC_DL_BissCrc6Calc | PASS | —（多项式 0x43 正确实现：`L28 B_POLY_LOW=16#03` + `L29 B_CRC_TOP=16#20` 溢出折回等价 0x43；`L55-67` MSB 先出、`L68` 结果限 6 位；回代 `uBits=1,frame=0x1→0x03`、`frame=0→0x00` 吻合） |
| 36 | FC_DL_SsiTurnSplitCalc | PASS | —（`L43/49` 双闸；`L62-64` 越宽掩码 `uI >= nTot`；`L75 SHR` 移位量 ≤31） |
| 37 | FC_DL_BissAckBitChk | MINOR | M1 `L31 N_BITS_MAX` 声明后零引用，`L48` 改用字面量 `32`（R526_CONST_ZERO_REF 死常量）。M2 `L49`（有效位越域）与 `L54`（位位置越域）共用 `1001`，码表 `L11` 只登记后者 → 归因不唯一（R190）。修法：`L48` 用常量；`L49` 改 `1001`、`L54` 改新码如 `1006` |
| 38 | FB_DL_SsiReadSeq | PASS | —（出口闸 `L187-193` 故障时强制 `udPosOut=0` + `bValid=FALSE`，非仅置标志；`L108` 帧就绪优先于 `L110` 超时（R275）；`L165-173` 撤使能清 `_bClk/_bValid/_udPos/_nTry` 且 `_nErr` 按设计由复位沿清，注释未越权声明） |

---

## 2 十二项定向扫查汇总（含行号证据指向）

| # | 扫查项 | 结论 | 证据 / 命中 |
|---|---|---|---|
| 1 | 除零 / 越界（R17 E059） | **除零 100% 有闸（19 处除法点：15 变量除子全数前置判据 + 4 常量除子）**；越界类缺陷 5 处 | 变量除子闸：`ImpPosCorr:69`(←55,62)、`Admit:86`(←64)/`94`(←88)、`ContactStiff:95`(←86)、`RevGuard:79`(←63)、`Tilt:70,71`(←64)、`MsaRepro:53`(←46)、`GrrRatio:56,57`(←45)、`Ndc:48`(←43)、`MsaBias:58`(←52)/`59`(←52)/`60`(←52)、`BitDensity:57`(←42)；常量除子：`ImpParam:73,74`(/1000)、`Admit:74`(/1000)、`JumpChk:64`(/2)。越界缺陷：#23 `L56` 加法回绕、#12 `L53` INT 乘法溢出、#34 `L47-48` 先转换后判域、#24/#25 循环域未按 nWidth 限界、#28 位计数未掩蔽 |
| 2 | 非有限值（R19）闸断实值出口 | 36 件合规；**2 件不合规** | 合规范式：`L43-46`(ImpPosCorr)/`L51-57`(ImpParam)/`L29-34`(MSA 四件)/`L54-57`(Tilt) 均 `x<>x` + `(x-x)<>0` 双判，且故障分支 `RETURN` 前出口已预置 0.0/FALSE。不合规：#8 `fRevThr` 缺失（`L53-55` vs `L63`）、#6 `fInPosBand` 缺失（`L48-53` vs `L60`） |
| 3 | 判据同源（先夹后判／判据恒真） | 无「先 LIMIT 再判超限」；1 处判据因先转换而恒假 | #34 `L47-48`；其余件判据一律取未夹原始入参并注释（`ImpPosCorr:42`、`ContactDetect:8`、`OffsetLimit:13`、`RevGuard:7`、`InsertSeq:85`） |
| 4 | 冷启动初值（R21） | 38/38 合规 | 4 个 FB 全用 VAR 初值（`InsertSeq:49-57`、`MsaGrr:52-63`、`OHSel:46-54`、`SsiRead:47-59`）+ 复位沿同款初始化块；无学习/积分状态故 `_bInit` 非必需；FC 出口全部前置预置（`ImpPosCorr:36-40` 等 34 件一致） |
| 5 | 跨拍状态清零（R20） | 3 件漏清（MINOR，均在启动沿被重清） | `InsertSeq:182-190` 漏 `_nAttempt`；`MsaGrr:174-181` 漏 `_nPart/_nAppr/_nTrial`；`OHSel:167-174` 漏 `_nIdx`。合规样板：`SsiRead:165-173` 全清 + `L82` 复位段全清 |
| 6 | 使能门覆盖（R22） | **2 件 MAJOR**（后段超时块覆盖使能门） | `InsertSeq:192`（缺 `AND bEnable`，虚假 1315）、`MsaGrr:183,188`（缺 `AND bEnable`，虚假 1402/1414）。合规样板：`SsiRead:187-193`、`OHSel:167-179 → 189-193`（使能段在出口映射之前，后段不再改判） |
| 7 | 状态机 CASE 兜底 | 4/4 合规；枚举成员 ⊆ CASE 标签 100% | ELSE 兜底 + 迁故障相 + 置 `_bFault`：`InsertSeq:175-179`、`MsaGrr:167-171`、`OHSel:153-157`、`SsiRead:158-162`。枚举 25 个成员逐一有独立标签（无落 ELSE 的合法终态，FB32-5 合规） |
| 8 | TON/R_TRIG 无条件刷新 | 4/4 合规 | 全部在 CASE 之前：`InsertSeq:69-73`、`MsaGrr:74-80`、`OHSel:69-71`、`SsiRead:71-75`。`TON.IN` 均 = 相驻留 ∧ `NOT _bFault`（`InsertSeq:73`、`MsaGrr:79,80`、`OHSel:71`、`SsiRead:74`），无业务条件补集（R145 合规） |
| 9 | 量纲 / 系数（R23） | 55/56 行拟合；1 处量级异常 + 1 处注释例错 | 见 §3。量级异常 #28（密度 2.0 应为 1.0，差 2×，属域外位计入而非系数错）；注释例错 #31 `L7` |
| 10 | 双语注释（R5） | 38/38 合规：**599 条声明**（574 条 `VAR/VAR_INPUT/VAR_OUTPUT/VAR CONSTANT` + 25 个枚举成员）全数「中文 + 英文≥3 字母」，无空注释、无中文单语 | 逐声明行机检（剥离 `(* *)` / `//` 后校验）；同时验证 R92 禁词 0 命中、R68① 「/」分隔中英为本轮全库统一口径（见 §7 系统项 S7） |
| 11 | 语法收尾 | 38/38 合规 | `(*`↔`*)` 配平 38/38（每文件 2~11 对）；`IF/END_IF`、`CASE/END_CASE`、`FOR/END_FOR`、`WHILE/END_WHILE` 分族计数各差 0（剥离注释后统计，避免注释中 `CASE`/`FOR` 干扰）；声明分号 **599/599**；FC 以 `END_FUNCTION`、FB 以 `END_FUNCTION_BLOCK` 收尾 38/38；全角 `（）` 误用 **0 处** |
| 12 | 接口自洽 / R14 | 38/38 合规 | 每个 `VAR_OUTPUT` 在每条返回路径均有赋值（前置预置段 + 统一出口段，38 件同一范式）；FB 内 `PROPERTY` **0 处**，`IMPLEMENTS` 0 处，无接口契约量重声明（实战规则 11① 合规） |

---

## 3 代数值回代表（R23，共 56 行；4 族各 ≥4 件）

### A 力控柔顺族（10 行，9 件）

| 件 | 算式 | 复算值 | 件内声明 | 判定 |
|---|---|---|---|---|
| FC_DL_ImpedancePosCorrCalc | (10 − 0.5×2)/40 | **0.225 mm** | 0.225 mm | 拟合（k=40 N/mm ∈[10,10⁴]，c=0.5 N/(mm/s) ∈[0.1,100]，偏差 µm 级→mm 级合规） |
| FC_DL_ImpedanceParamCalc | k=4×100²/1000；c=2×0.7×4×100/1000 | **40.0 N/mm / 0.56 N/(mm/s)** | 40 / 0.56 | 拟合（SI→N/mm 除 1000 方向正确，非倒数） |
| FC_DL_AdmittanceFilterStep | 50/(5/0.002+300) | **0.017857 m/s = 17.86 mm/s** | 17.86 mm/s | 拟合（kg/s 与 N·s/m 同量纲，分母和合法） |
| FC_DL_ContactDetectHystCalc | F=5/3/1.9/4，thrOn=5 thrOff=2 | **TRUE / 保持TRUE / FALSE / 保持FALSE** | 同 | 拟合（滞环带宽 3 N 有效，无抖动） |
| FC_DL_ContactStiffnessEstCalc | 4.0/0.20 | **20.0 N/mm** | 20 N/mm | 拟合（DX=0.2 ≫ 闸 0.01） |
| FC_DL_ComplianceRampProfileCalc | 100 N/s × 0.01 s | **1.0 N/拍** | 1.0 N/拍 | 拟合（40 拍达 50 N 上限→30 N 包络） |
| FC_DL_ComplianceOffsetLimitCalc | offset 2.0 限 1.5；vel 25 限 20 | **1.5 mm / 20 mm/s，锁存置位** | 同 | 拟合 |
| FC_DL_ImpedanceReversalGuardCalc | (5−8)/0.01 | **−300 N/s，\|ΔF\|=3 ≥ 2 → 跳闸** | −300 N/s | 拟合（符号翻转 + 幅值双判成立） |
| FC_DL_AssemblyTiltFromTorqueCalc | M/K×180/π | **2.2918° / −1.1459° / 合成 2.5623°** | 2.292 / −1.146 / 2.562 | 拟合（≤5° 小角近似域内，误差 0.13%） |
| FB_DL_ComplianceInsertSeq | 0.5 N/拍至 20 N 上限 | **40 拍 = 0.4 s @10 ms** | 未给 | 拟合（插入力 20 N 级，深度 10 mm、容差 0.1 mm 量级合理） |

### B MSA 族（10 行，8 件）— 链式闭合验证

| 件 | 算式 | 复算值 | 件内声明 | 判定 |
|---|---|---|---|---|
| FC_DL_MsaRepeatabilityCalc | 0.5 × 0.8862 | **0.4431 mm** | 0.4431 | 拟合 |
| FC_DL_MsaReproducibilityCalc | √((0.3×0.5231)² − 0.4431²/9) | **0.053026 mm** | 0.05302 | 拟合（根号内 0.002811 > 0） |
| FC_DL_MsaPartVariationCalc | 0.8 × 0.4030 | **0.3224 mm** | 0.3224 | 拟合（5 件→索引 3→K3=0.4030，AIAG 口径一致） |
| FC_DL_MsaGrrRatioCalc | √(EV²+AV²) | **GRR = 0.446262 mm** | 0.4463 | 拟合 |
| FC_DL_MsaGrrRatioCalc | 100×GRR/TV、100×PV/TV | **81.09 % / 58.59 %** | 81.1 % / 58.5 % | 拟合（GRR% ∈[0,100] ✓） |
| FC_DL_MsaTotalVariationCalc | √(0.446262² + 0.3224²) | **0.550537 mm** | 0.5503 | 拟合（相对偏差 **0.043 %**，远小于 10× 阈值；与 GrrRatio 所用 TV 自洽） |
| FC_DL_MsaNdcCalc | 1.41×0.3224/0.446262 | **1.01865 → TRUNC = 1** | 1.0173 → 1 | 拟合（整除点 1.41 → 1，未 +1，R153 合规） |
| FC_DL_MsaBiasCalc | bias=(10.05−10.00)；%bias=100×0.05/0.5；t=0.05/(0.05/√25) | **0.05 mm / 10.0 % / t=5.0** | 0.05 / 10 % / 5.0 | 拟合（t>2.064 显著；线性度% 个位到几十量级 ✓） |
| FC_DL_MsaStabilityChk | 10.09−10.02；越 UCL/LCL 组数 | **0.07 mm / 2 组** | 0.07 / 2 | 拟合（10.06=UCL 严格大于判据不计，正确） |
| FB_DL_MsaGrrStudySeq | nPlan = nPartCnt×nApprCnt×nTrialCnt = 10×3×3 | **90 个样本** | 未给 | 拟合（`L161-163` 循环累加 10 次 ×9 = 90） |

> **MSA 族链式闭合结论**：EV→AV→GRR→TV→%GRR→ndc 六件串接后，TV 自洽值 0.550537 与声明 0.5503 相对偏差 0.043 %，%GRR 81.09 % 与声明 81.1 % 一致 —— **本族无系数错、无量级错**。

### C 独热 / 温度计码族（18 行，10 件）

| 件 | 算式 | 复算值 | 件内声明 | 判定 |
|---|---|---|---|---|
| FC_DL_OneHotEncodeWord | SHL(16#0001, 15) | **16#8000** | 16#8000 | 拟合（掩码位数 ≤ WORD 16 位 ✓） |
| FC_DL_OneHotEncodeWord | idx=4, width=4 | **拒算返 16#0000 + 0802** | 同 | 拟合（不静默夹取） |
| FC_DL_OneHotDecodeWord | 16#8000 / 16#0020 | **15 / 5** | 15 / 5 | 拟合 |
| FC_DL_OneHotDecodeWord | 16#0003 | **bMultiHot=TRUE，返 −1** | 同 | 拟合 |
| FC_DL_OneHotMultiChk | 16#0005 AND 16#000F 置位数 | **2** | 2 | 拟合（bMatch=TRUE） |
| FC_DL_BinaryToThermometerWord | idx=3,w=8 低位起 | **16#000F（4 个连续 1 = idx+1）** | 16#000F | 拟合 |
| FC_DL_BinaryToThermometerWord | idx=3,w=8 高位起（整字镜像） | **16#F000** | 16#F000 | 拟合 |
| FC_DL_BinaryToThermometerWord | idx=20,w=8 | **16#00FF + bSat** | 16#00FF sat | 拟合（但见 #23 的 INT_MAX 反例） |
| FC_DL_ThermometerToBinaryWord | 16#0007 → (nOn, idx, broken) | **(3, 2, FALSE)** | (3,2,FALSE) | 拟合（1 的个数=电平值 ✓） |
| FC_DL_ThermometerToBinaryWord | 16#000B | **(3, 1, TRUE)** | (3,1,TRUE) | 拟合（断码回最后连续位，非最高位置号） |
| FC_DL_ThermometerMonoChk | 16#0007 → (首错, 跳变) | **(−1, 1)** | (−1, 1) | 拟合 |
| FC_DL_ThermometerMonoChk | 16#000B | **(2, 3)** | (2, 3) | 拟合 |
| FC_DL_OneHotStairPairCalc | bit3 → 上/下阶梯 | **16#000F / 16#FFF8** | 同 | 拟合（交集 = 单热位） |
| FC_DL_OneHotStepShift | bit7,w=8,向上+饱和 | **idx→7 + bAtBound** | 同 | 拟合 |
| FC_DL_OneHotStepShift | bit7,w=8,向上+回绕 | **idx→0 = 16#0001** | 同 | 拟合 |
| FC_DL_BitDensityCalc | 16#00FF / 16 | **0.5** | 0.5 | 拟合 |
| FC_DL_BitDensityCalc | 16#FFFF / w=8 | **2.0 → 触发 1002 兜底** | 应 ≤1.0 | **量级异常（2×，域外位计入）→ MINOR #28** |
| FB_DL_OneHotSelectorSeq | start=0,end=7,500 ms/步 | **8 步一圈 = 4 s** | 未给 | 拟合（正常组态；反常组态见 #29 X1） |

### D SSI / BiSS 编码器族（18 行，10 件）

| 件 | 算式 | 复算值 | 件内声明 | 判定 |
|---|---|---|---|---|
| FC_DL_SsiFrameParityCalc | 0x5, uBits=8, 偶 | **校验位 0**（2 个 1，和为偶） | 0 | 拟合 |
| FC_DL_SsiFrameParityCalc | 0x7, uBits=8, 偶 / 奇 | **1 / 0** | 1 / 0 | 拟合 |
| FC_DL_SsiFrameAssemble | 0x05<<12 OR 0x0234 | **16#5234**（17 位 ≤32） | 16#5234 | 拟合 |
| FC_DL_SsiFrameAssemble | 头注释例 16#1234 作 12 位字段 | **bit12 已越 12 位 → 0903 拒算返 0** | 注释称「掩蔽得 16#0234」 | **注释例错 → MINOR #31** |
| FC_DL_SsiPosFieldExtract | (16#5234 SHR 12) AND 16#1F | **16#05** | 16#05 | 拟合 |
| FC_DL_SsiPosFieldExtract | 16#5234 AND 16#0FFF | **16#0234** | 16#0234 | 拟合 |
| FC_DL_SsiTurnSplitCalc | 16#5234 拆 12/5 | **单圈 16#0234 / 多圈 16#05** | 同 | 拟合 |
| FC_DL_SsiBitLenValidChk | 30+4=34 越 32 | **返回 32**（先压状态位 32−30=2） | 32 | 拟合 |
| FC_DL_SsiBitLenValidChk | 0+2 | **返回 3**（数据位抬到 1） | 3 | 拟合 |
| FC_DL_SsiPosJumpChk | 4000→100, cpr=4096 | **+196 → 不跳变** | +196 | 拟合（先归一再比阈，顺序正确） |
| FC_DL_SsiPosJumpChk | 100→3000, cpr=4096 | **−1196 → 跳变** | −1196 | 拟合（真实反转） |
| FC_DL_BissCrc6Calc | uBits=1, frame=0x1 | **16#03** | 16#03 | 拟合（多项式 0x43 折叠等价 ✓） |
| FC_DL_BissCrc6Calc | uBits=8, frame=0x00 | **16#00** | 16#00 | 拟合 |
| FC_DL_BissCrc6Calc | uBits=6, frame=0x3F | **16#02** | 未给 | 拟合（结果域恒 ≤6 位） |
| FC_DL_BissAckBitChk | 16#0004，timeout bit=2 | **bTimeout=TRUE** | 同 | 拟合 |
| FC_DL_SsiTurnSplitCalc | 分辨率 360/2^12 | **0.087891 °/计数** | 未给 | 拟合（cpr 4096 = 2¹²，与 12 位单圈自洽 ✓） |
| FB_DL_SsiReadSeq | nRetryMax=3, tClockTimeout=10 ms | **最多 4 次尝试 ≈ 40 ms** | 未给 | 拟合（配比：> 编码器启动、< 上位看门狗） |
| FC_DL_BissCrc6Calc | 帧长口径 = 数据位 + 起始位 + CRC 位 | **CRC-6 占 6 位 + 起始/应答/超时各 1 位** | 分工见 `FC_DL_BissAckBitChk:5-6` | 拟合（帧长分解在三件间自洽，无重叠计价） |

> 量级异常汇总：仅 1 处（#28 BitDensityCalc 2.0 vs 1.0，2×），不足 10× 故记 MINOR 而非 MAJOR；无任何系数方向错（无 277× 类倒数错）、无单位口径反接。

---

## 4 三道去重结论（全量 38 件，未抽样）

### 4.1 道1 名称（vs registry 2,081 条）

- 精确同名：**0**
- 规范化同名（去 `FB_/FC_/DL_/I_/ST_/E_` 后比对）：**0**
- 编辑距离 ≤3 近名：**0**（最近候选距离 >3，如 `FC_DL_MsaNdcCalc` vs `FC_DL_NthRoot`=8）
- 结论：**道1 拦截 0 件**

### 4.2 道2 签名指纹（入参+出参类型序列）

- 全 REAL 桶剔除 **7 件**（入参全为 REAL）：`FC_DL_ImpedancePosCorrCalc`、`FC_DL_ImpedanceParamCalc`、`FC_DL_AssemblyTiltFromTorqueCalc`、`FC_DL_MsaRepeatabilityCalc`、`FC_DL_MsaGrrRatioCalc`、`FC_DL_MsaTotalVariationCalc`、`FC_DL_MsaNdcCalc`
- 非全 REAL 入参桶 31 件逐件与在册 1,847 件（可解析签名）对拍：
  - 完全同签名（入参序列 + 出参序列全同）：**0**
  - 入参与出参类型多重集全同：**1** → `FC_DL_OneHotEncodeWord`(INT,INT → WORD) ~ `FC_DL_BitMaskRange`(INT,INT → DWORD)。**判为不同件**：BitMaskRange 构造 `uLo..uHi` **区间**掩码（DWORD，含空区间故障码），OneHotEncode 构造**单热位**字（WORD，含位号/宽度双越域码）→ 0 处语义等价，属同形不同义（历史假阳性形态）。
- 指纹库 1,549 条中无一件与 38 件同名 → 全为新件
- 结论：**道2 拦截 0 件**（若未剔除全 REAL 桶，将产生 1 条假阳性 `FC_DL_MsaGrrRatioCalc ~ FC_DL_PotlineBathTempDeviationCalc`，两者仅"4×REAL→REAL,REAL,BOOL,BOOL,UDINT"同形）

### 4.3 道3 语义（同族 + 同输入形态 + 同输出语义）

族内既有件比对（registry 全量检索 `Msa|OneHot|Thermo|Ssi|Biss|Stair` 等词根）：

| 族 | 既有件数 | 本轮新件 | 语义判定 |
|---|---|---|---|
| 力控柔顺（阻抗/导纳/接触/柔顺/倾角） | 14（`FC_DL_HydroCylForceCalc`/`FC_DL_SwivelHeadTiltLimitCalc` 等） | 10 | **新语义域**：既有件为液压/夹持/切削力的**稳态力计算**；本轮为**阻抗-导纳动力学参数与柔顺顺控**（k、c、dx、ΔF/Δx、相序），输入形态（力误差/速度误差/刚度/阻尼）无对应件 |
| MSA 测量系统分析 | **0**（`Msa` 词根仅命中无关件 `FC_DL_DmsAngleConvert`） | 9 | **全库首创族**，无同义件 |
| 独热/温度计码 | **0**（`OneHot`=0、温度计码型件=0；`FC_DL_BinaryToGray/GrayToBinary` 为二进制↔格雷，非独热/温度计） | 10 | **全库首创族**；`FC_DL_PriorityEncodeWord` 为多热取一，与本族「零热/多热显式拒算」语义相反且已在头注释 `OneHotDecodeWord:6` 声明分工 |
| SSI/BiSS 编码器 | **0**（`Ssi`/`Biss` 名字命中均为无关件） | 9 | **全库首创族**；帧拼/拆/字段提取/跳变/CRC-6/校验位六件互补无重叠 |

- 有效变体（不拒收，逐条说明「新增工程价值」）：
  1. `FC_DL_SsiFrameParityCalc` ~ `FC_DL_ParityCalc`(LWORD) / `FC_DL_ParityEvenLword`(DWORD) —— **容器位宽变体 + 新增三值**：DWORD 容器、有效位宽掩蔽、**与接收校验位比对（bParityErr）+ 有效位置位计数（nBitCnt）**；既有件只出单校验位。属防误杀口径内（精度/位宽变体），**存疑放行**见 4.4
  2. `FC_DL_BissCrc6Calc` ~ `FC_DL_Crc8`/`FC_DL_Crc16Generic`/`FC_DL_HashCrcLikePoly` —— **位宽变体（6 位）+ 数据形态变体**：单 DWORD 位级（MSB 先出）、固定 BiSS 多项式 0x43；既有 HashCrcLikePoly 为 DWORD 数组字节级、多项式可配 → 不同位宽域
  3. `FC_DL_BitDensityCalc` ~ `FC_DL_BitCount`/`BitCountOnes`/`LwordBitCount` —— **输出语义变体**：主出口为密度比（0..1）而非计数；容器 WORD 16 位（既有为 DWORD/LWORD）
  4. `FC_DL_AssemblyTiltFromTorqueCalc` ~ `FC_DL_SwivelHeadTiltLimitCalc` —— 前者力矩→倾角**反算**，后者倾角指令**钳位+角速度限幅**，输入输出互不重叠
- 结论：**道3 拦截 0 件，拒收 0 件**

### 4.4 存疑放行清单（供 S0 复议）

| 件 | 与之高度重叠 | 相似点 | 放行理由 |
|---|---|---|---|
| `FC_DL_SsiFrameParityCalc` | `DL_MathData/FC_DL_ParityCalc.st`（LWORD+nWidth+偶奇选择→单校验位） | 同为「低 nWidth 位置位总数模 2 取奇/偶」，同为纯函数无状态 | ①容器 DWORD vs LWORD（位宽变体）；②新增「与接收校验位比对」输出 `bParityErr` 与 `nBitCnt`，可替代的是**两件组合**而非单件；③命名带 `Ssi` 前缀并与 `FC_DL_SsiFrameAssemble` 同族（帧内校验位），迁移价值独立。**建议 S0 裁决是否要求改名/合并为 `FC_DL_ParityCalc` 的一个 `bCompare` 分支** |

---

## 5 拒收清单

**本轮拒收 0 件。** 38 件均可入库（其中 5 件 MAJOR 派 S6 修复后回本席复检）。无「疑似重复」类结论（本席纪律：无具体重复对象与相似点即不出拒收结论）。

---

## 6 R5 / R12 复核（任务四）

### 6.1 四个新枚举全库唯一性 —— 4/4 通过

| 枚举 | TYPE 定义处数 | 属主文件 | 成员数 | 外部引用文件 | 成员↔CASE 标签 |
|---|---|---|---|---|---|
| `E_DL_ComplInsertPhase` | **1** | `DL_Motion/FB_DL_ComplianceInsertSeq.st:13-23` | 7 | 0 | 7/7 全有独立标签（`L112-174`）+ ELSE 兜底 |
| `E_DL_MsaGrrStudyPhase` | **1** | `DL_Algo/FB_DL_MsaGrrStudySeq.st:15-25` | 7 | 0 | 7/7（`L111-164`）+ ELSE |
| `E_DL_OneHotSelPhase` | **1** | `DL_Base/FB_DL_OneHotSelectorSeq.st:13-21` | 5 | 0 | 5/5（`L111-149`）+ ELSE |
| `E_DL_SsiReadPhase` | **1** | `DL_Device/FB_DL_SsiReadSeq.st:14-23` | 6 | 0 | 6/6（`L100-154`）+ ELSE |

- 全库扫描（排除 `_archive/_quarantine/_tmp/_Staging_Raw/_AI_Training/_TESTS/_docs`）确认：4 个枚举均**仅 1 处 `TYPE ... END_TYPE`**，无重声明（实战规则 11③ / FB51-7① 合规）；4 件头注释均写「枚举归属 Ownership：… 归属本文件，全库唯一」（`InsertSeq:11`、`MsaGrr:13`、`OHSel:11`、`SsiRead:12`）
- 枚举成员全部 `:=` 赋值（无单冒号，FB51-6③ 合规）；成员注释中英双语且无空注释

### 6.2 空注释 / 中文单语变量 —— 0 命中

- **599 条声明**（574 条 `VAR/VAR_INPUT/VAR_OUTPUT/VAR CONSTANT` + 25 个枚举成员）逐行机检：**同行 `//` 注释缺失 0 处、空注释 0 处、缺中文 0 处、缺英文（≥3 字母）0 处**
- 禁词 `同上|同前|见上|ditto|idem|TODO|待补充` 38/38 全文 **0 命中**（R92 合规）

---

## 7 系统性漏洞清单与规则建议（供 S0 写入红线）

| # | 现象（行号/计数证据） | 分级 | 规则建议 |
|---|---|---|---|
| **S1** | **码位为「件内局部」编号，非全库唯一**：DL_Algo `16#0002_` 段 626 个码位中 **53 个被 ≥2 件共用，涉 183 件次**。本轮 `FC_DL_MsaNdcCalc:38` 与 `FB_DL_LowPassFilter:113` 撞 `16#0002_1001`；`FC_DL_MsaBiasCalc:47` 与 `FB_DL_SecondOrderFilter:187` 撞 `1101`；`FB_DL_MsaGrrStudySeq:97` 与 `FB_DL_Differentiator:118` 撞 `1401`；另有 `FC_DL_MsaLinearityCalc` 与 `FB_DL_HighPassFilter` 撞 `1201` | 既有系统性口径（**非本轮新引入**，故不判 CLASH） | 建议 S0 明确「组件内部 `eErr` 码是否要求全库唯一」：若要求唯一 → 需全库重派号（183 件次）并设机检「派号前跑全库唯一性断言」；若不要求 → 在编码规范写明「组件 `eErr` 为件内局部码，跨件不可比」，并在 `eErr → 总线事件码` 的映射层强制带 组件 ID 前缀，防 HMI 误读 |
| **S2** | **撤使能后段超时块未串使能门，4 个 FB 中 2 个同型**：`FB_DL_ComplianceInsertSeq:192`（虚假 1315）、`FB_DL_MsaGrrStudySeq:183/188`（虚假 1402/1414）。两件均为「段 N 撤使能 → 段 N+2 用本拍已求值的 `ton*.Q` 置故障」结构 | **红线候选（MAJOR 同型 2 件）** | 红线：「`*_Seq` 类 FB 中，`CASE` 之后的第一个 `IF ton*.Q` 块必须以 `AND bEnable` 收口（或把超时块整体前移到撤使能段之前）」；机检锚点：`END_CASE` 之后 5 行内的 `IF ton*.Q THEN` 条件串缺 `bEnable` 即 FAIL |
| **S3** | **撤使能段注释声明「清全部保持量」但实际漏清**：3/4 FB 同型（`InsertSeq:182-190` 漏 `_nAttempt`、`MsaGrr:174-181` 漏 `_nPart/_nAppr/_nTrial`、`OHSel:167-174` 漏 `_nIdx`）；三处均因「下轮启动沿重清」而无实际污染，故记 MINOR | MINOR 同型 3 件 | 机检锚点：撤使能段内被赋值的标识符集合 **⊇** VAR 区中名字含 `Cnt/Idx/Step/Attempt/Part/Appr/Trial` 的标识符集合；不等即挂账（口径统一，避免后续重构把启动沿清零点删掉时暴露真故障） |
| **S4** | **位宽类件的逐位循环域与 `nWidth` 脱钩**：`FC_DL_BitDensityCalc:49`、`FC_DL_ThermometerToBinaryWord:54`、`FC_DL_ThermometerMonoChk:57,66` 均写死 `0 TO 15`，而 `FC_DL_OneHotDecodeWord:50/75` 同族却有越宽闸 → 族内口径分裂 | MINOR 同型 3 件 | 红线：「带 `nWidth` 入参的位域类件，逐位循环上界必须由 `nWidth` 派生（`TO (nWidth-1)`），禁写死容器位宽」；判据：源码出现 `0 TO 15`/`0 TO 31` 且同文件存在 `nWidth` 入参即 FAIL |
| **S5** | **R140 委托优先执行缺口**：3 件直接调内建 `SQRT(`（`MsaGrrRatio:50`、`MsaTotalVariation:41`、`MsaReproducibility:67`），库内已有内核 `DL_MathData/FC_DL_SqrtEx`（带域卫士）；`FC_DL_BitDensityCalc:49-54` 内联 popcount，库内已有 `FC_DL_BitCount`/`FC_DL_BitCountOnes` | MINOR 同型 3+1 件（**需 S0 裁决是否升格**） | 机检锚点（R140 判据的落地化）：「新件正文出现 `SQRT(` / `EXPT(` / `MOD` 而文件非内核属主 → 挂账」白名单 = `FC_DL_SqrtEx`/`FC_DL_PowIntSat`/`FC_DL_IntModPowUdint` 等属主文件；同时给 `FC_DL_BitCount` 加「popcount 唯一属主」白名单 |
| **S6** | **头注释手算例未经脚本对拍，出现自相矛盾**：`FC_DL_SsiFrameAssemble:7`（`16#1234` 作 12 位字段，实为 0903 拒算，注释却称掩蔽得 `16#0234`）；`FC_DL_ComplianceRampProfileCalc:10-11`（拍号差 1）。另一类为「头码表漏登记正文码」（`OneHotStepShift:11` 缺 0F03；`BissAckBitChk:11` 与 `L49/L54` 两因共用 1001） | MINOR 4 处 | 依 R96 实战规则 23（验收两列分离）扩展：「头注释手算例必须由可复现脚本生成并附脚本路径；码表声明的码字集合必须与正文 `16#...` 赋值集合逐项相等」；机检锚点：头注释 `错误码：` 行的码集合 vs 正文码集合求对称差，非空即 FAIL |
| **S7** | **中英注释分隔符全库统一为「 / 」**，与实战规则 12① 冲突（「中英并列用 ｜ 或分号，禁用 `/` 分隔」）：本轮 38 件共 **1,590 处**命中（如 `ImpPosCorr:17`、`SsiRead:26`） | 全库口径冲突（**需 S0 裁决**） | 二选一：①修订规则 12①，把「/」列为合法中英分隔符（全库既有 2000+ 件同型，改规则成本最低）；②保持规则，则需全库注释批量返工（成本高、零功能收益）。本席建议 ①，并在规则中补「`/` 仅允许出现在注释区，代码区禁作除号替代」 |
| **S8** | **38/38 头注释为中文「版本：v1.0.0」，无 ASCII `VERSION:`** → L1 `VER_HEADER` 机检对本批全失效（`GATE_R96.stats.l1.minor_systemic` 已记录） | 需 S0 裁决（机检口径 vs 注释口径） | 建议改机检正则兼容「版本：vX.Y.Z」，而非要求 38 件改头注释（同 S7，优先改机检以保历史一致性）；若坚持 ASCII，则须补「头注释模板必须含 `VERSION:` 与 `DATE:` 两行 ASCII」派单原文（实战规则 4 派单必附样板） |

---

## 8 S6 派工单（MAJOR，行号级）

| 序 | 件 | 行号 | 缺陷 | 最小修法 |
|---|---|---|---|---|
| 1 | FC_DL_ImpedanceReversalGuardCalc | **L62-63** | `fRevThr` 未进非有限闸，NaN/Inf 使跳闸判据（L95）恒假 → 保护静默失效且 `bOk=TRUE` | `L62` 条件串首部插入 `(fRevThr <> fRevThr) OR ((fRevThr - fRevThr) <> 0.0) OR` |
| 2 | FB_DL_ComplianceInsertSeq | **L192** | 段 8 相外超时块未串使能门 → 撤使能后虚假 1315 故障锁存 | `IF tonPhase.Q THEN` → `IF tonPhase.Q AND bEnable THEN` |
| 3 | FB_DL_MsaGrrStudySeq | **L183、L188** | 两窗超时块未串使能门 → 撤使能后虚假 1402 / 1414 故障锁存 | 两处 `IF ton*.Q THEN` → `IF ton*.Q AND bEnable THEN` |
| 4 | FC_DL_BinaryToThermometerWord | **L56-61** | `nOn := nIdx + 1` 在 `nIdx=32767` 时回绕为负，饱和语义反转为输出 `16#0000` 且 `bOk=TRUE` | 先判 `IF nIdx >= nWidth THEN nOn := nWidth; bSat := TRUE; eErr := 0B03 ELSE nOn := nIdx + 1 END_IF`（删去原 L57-61 的 `nOn > nWidth` 分支） |
| 5 | FB_DL_OneHotSelectorSeq | **L85-94、L161** | ①缺方向-区间一致性闸 → `start>end ∧ bDirUp ∧ bWrap` 时 7/8 间 livelock，永不 `bDone`、不报故障；②出口位号上限用 `N_WIDTH_MAX-1`(=15) 而非 `nWidth-1` → 越配置位宽独热字外送 | ①`L85` 条件串增 `OR (bDirUp AND (nStartBit >= nEndBit)) OR (NOT bDirUp AND (nStartBit <= nEndBit))` + 新码 `1106` 方向区间矛盾；②`L161` 改 `(_nIdx <= (nWidth - 1))` |

---

## 9 复检声明

本席（S5）本轮未修改任何 `.st` 文件；上表 5 件 MAJOR 由 **S6** 修复后回本席复检。复检时本席与修复人非同源（修复归 S6），复检结论将单独出具。
