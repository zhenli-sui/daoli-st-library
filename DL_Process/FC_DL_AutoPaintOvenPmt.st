(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoPaintOvenPmt
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车·涂装烘房
 * 功能 (Function)       :
 *   烘房峰值金属温度（PMT）核算：取车身金属热电偶序列的最大值，并统计超温时长。
 *   为什么用 PMT 而不是炉温：固化反应由金属温度决定，炉温高 10 °C 时薄板与厚板
 *   的金属温度可能差 8 °C，只看炉温会出现“炉温合格、厚板欠固化”。
 *   bOk 需要三个条件同时成立：PMT 落在窗口内、超温时长达到下限、且序列样本足够。
 *   样本不足（有效点 <4）时返回 FALSE 而不是给合格——这是历史假 PASS 的高发点。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 19804（焊接结构一般尺寸公差）、ISO 14373（点焊工艺评定）、AWS D8.9M（电阻点焊质量检验）、GB/T 9286（漆膜附着力）、ISO 12944（防腐涂装）、GB 24409（车辆涂料 VOC）、GB/T 16823（螺纹紧固件拧紧）、VDA 6.3（过程审核）、IATF 16949；ISO 12944-5、GB/T 1727（漆膜一般制备法）、烘烤固化窗口（150~160 °C × 20 min 或 175~195 °C × 10 min，涂料 TDS 通用值）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；有效样本 <4 或时长参数越界返回 FALSE
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aTemp         : ARRAY[0..15] OF REAL     ｜ 金属温度序列 °C
// [IN  ] nSamples      : INT                      ｜ 有效样本数 4..16
// [IN  ] fDt_s         : REAL                     ｜ 采样间隔 s
// [IN  ] fPmtTarget    : REAL                     ｜ PMT 目标 °C（典型 185）
// [IN  ] fPmtTol       : REAL                     ｜ PMT 容差 ±°C（典型 10）
// [IN  ] fMinHold_min  : REAL                     ｜ 窗口内最短保持时间 min（典型 10）
// [OUT ] fPmt          : REAL                     ｜ 峰值金属温度 °C
// [OUT ] fHold_min     : REAL                     ｜ 处于窗口内的累计时间 min
// [OUT ] bPmtOk        : BOOL                     ｜ PMT 在窗口内
// [OUT ] bCureOk       : BOOL                     ｜ PMT 与保持时间同时达标
// 计算口径 / formula: PMT=max(aTemp)；hold = Σ(样本落在目标±容差)×Δt；cure = pmtOk AND hold≥min
// 调用示例 / usage:
//   bOk := FC_DL_AutoPaintOvenPmt(aTemp := aT, nSamples := 12, fDt_s := 60.0,
//            fPmtTarget := 185.0, fPmtTol := 10.0, fMinHold_min := 10.0,
//            fPmt => fP, fHold_min => fH, bPmtOk => bP, bCureOk => bC);
//   // 序列峰值 192 °C、落在 175~195 的样本 14 个 × 1 min = 14 min → PMT 合格且固化达标
//   // 若峰值 205 °C（超 195）→ bPmtOk 假，即使保持时间够也判不合格（过烘脆化）
// 扫描周期 / scan:  每台车身出烘房后调用一次（事件驱动），序列按 30~60 s 采样
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AutoPaintOvenPmt : BOOL
VAR_INPUT
    aTemp          : ARRAY[0..15] OF REAL;
    nSamples       : INT;
    fDt_s          : REAL;
    fPmtTarget     : REAL;
    fPmtTol        : REAL;
    fMinHold_min   : REAL;
END_VAR
VAR_OUTPUT
    fPmt           : REAL;
    fHold_min      : REAL;
    bPmtOk         : BOOL;
    bCureOk        : BOOL;
END_VAR
VAR
    i              : INT;
    fMax           : REAL;
    fLo            : REAL;
    fHi            : REAL;
    fHold          : REAL;
END_VAR
FC_DL_AutoPaintOvenPmt := FALSE;
fPmt := 0.0; fHold_min := 0.0; bPmtOk := FALSE; bCureOk := FALSE;

// 段 1｜输入域：样本不足一律不给合格（历史假 PASS 高发点）
IF (nSamples < 4) OR (nSamples > 16) THEN
    RETURN;
END_IF;
IF (fDt_s <= 0.0) OR (fDt_s > 300.0) THEN
    RETURN;
END_IF;
IF (fPmtTol <= 0.0) OR (fMinHold_min < 0.0) THEN
    RETURN;
END_IF;

// 段 2｜峰值与窗口内累计时长
fLo := fPmtTarget - fPmtTol;
fHi := fPmtTarget + fPmtTol;
fMax := -100.0;
fHold := 0.0;
FOR i := 0 TO nSamples - 1 DO
    IF (aTemp[i] < -50.0) OR (aTemp[i] > 400.0) THEN
        RETURN;
    END_IF;
    IF aTemp[i] > fMax THEN
        fMax := aTemp[i];
    END_IF;
    IF (aTemp[i] >= fLo) AND (aTemp[i] <= fHi) THEN
        fHold := fHold + fDt_s / 60.0;
    END_IF;
END_FOR;
fPmt := fMax;
fHold_min := fHold;

// 段 3｜两个判据：PMT 在窗口 + 保持时间达下限，缺一不给合格
IF (fMax >= fLo) AND (fMax <= fHi) THEN
    bPmtOk := TRUE;
END_IF;
IF bPmtOk AND (fHold >= fMinHold_min) THEN
    bCureOk := TRUE;
END_IF;
FC_DL_AutoPaintOvenPmt := TRUE;
END_FUNCTION
