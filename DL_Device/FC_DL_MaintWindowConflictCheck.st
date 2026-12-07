(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintWindowConflictCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·维护窗口
 * 功能 (Function)       :
 *   维护窗口与生产计划的冲突检查：24 h 环形时间轴上求重叠，并给建议平移量。
 *   为什么要环形处理：夜班维护窗口 23:00~02:00 与凌晨生产 01:00~06:00 重叠，
 *   按线性时间算会把重叠算成负值直接漏判——这是排产系统最常见的逻辑错误。
 *   重叠按小时数给，不用布尔：重叠 0.5 h 与重叠 4 h 的处置完全不同。
 *   建议平移量取“窗口结束到生产开始”的间隔，让维护整体后移而不是压缩，
 *   压缩维护窗口是设备故障率上升的直接原因。
 *   最小间隔用于要求换型/清场时间，重叠为 0 但间隔不足也算冲突。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 8/9/10/11 章、IEC 62682、EEMUA 191 第 4/6/7 节、NAMUR NA 102、GB/T 21109（过程工业安全仪表系统）、IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（设备可靠性数据）、GB/T 19001 第 8.5 节（维护与不合格控制）；GB/T 19001 第 8.5.1 节（生产控制）、ISO 55000（资产管理）、TPM 计划维护（JIPM 教材第 4 章）、24 h 环形时间轴排程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；小时数越界返回 FALSE；时间按 0~24 h 环形折算
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fWinStart_h   : REAL                     ｜ 维护窗口开始（0~24 h）
// [IN  ] fWinDur_h     : REAL                     ｜ 维护窗口时长 h（≤24）
// [IN  ] fProdStart_h  : REAL                     ｜ 生产计划开始（0~24 h）
// [IN  ] fProdDur_h    : REAL                     ｜ 生产计划时长 h（≤24）
// [IN  ] fMinGap_h     : REAL                     ｜ 要求的最小间隔 h（换型清场）
// [OUT ] fOverlap_h    : REAL                     ｜ 重叠小时数
// [OUT ] fGap_h        : REAL                     ｜ 窗口结束到生产开始的最小间隔 h（环形）
// [OUT ] bConflict     : BOOL                     ｜ 重叠 >0 或间隔不足
// [OUT ] fSuggestShift_h : REAL                     ｜ 建议整体后移量 h
// 计算口径 / formula: 按 24 h 环形展开求交；gap=mod(prodStart−(winStart+winDur),24)；conflict: overlap>0 或 gap<minGap
// 调用示例 / usage:
//   bOk := FC_DL_MaintWindowConflictCheck(fWinStart_h := 23.0, fWinDur_h := 3.0,
//            fProdStart_h := 1.0, fProdDur_h := 5.0, fMinGap_h := 0.5,
//            fOverlap_h => fOv, fGap_h => fG, bConflict => bC, fSuggestShift_h => fSh);
//   // 窗口 23~02（跨零点）、生产 01~06 → 重叠 1.0 h（01~02）→ 冲突
//   // 建议后移 = 生产结束(06) − 窗口结束(02) = 4 h，即窗口改到 03~06 之后
// 扫描周期 / scan:  排程时调用一次，或每班核对一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintWindowConflictCheck : BOOL
VAR_INPUT
    fWinStart_h    : REAL;
    fWinDur_h      : REAL;
    fProdStart_h   : REAL;
    fProdDur_h     : REAL;
    fMinGap_h      : REAL;
END_VAR
VAR_OUTPUT
    fOverlap_h     : REAL;
    fGap_h         : REAL;
    bConflict      : BOOL;
    fSuggestShift_h : REAL;
END_VAR
VAR
    fWe            : REAL;
    fPe            : REAL;
    fS1            : REAL;
    fE1            : REAL;
    fS2            : REAL;
    fE2            : REAL;
    fLo            : REAL;
    fHi            : REAL;
    fOff           : REAL;
    k              : INT;
    fOv            : REAL;
    fGap           : REAL;
    fSh            : REAL;
END_VAR
FC_DL_MaintWindowConflictCheck := FALSE;
fOverlap_h := 0.0; fGap_h := 0.0; bConflict := FALSE; fSuggestShift_h := 0.0;

// 段 1｜输入域
IF (fWinStart_h < 0.0) OR (fWinStart_h >= 24.0) THEN
    RETURN;
END_IF;
IF (fProdStart_h < 0.0) OR (fProdStart_h >= 24.0) THEN
    RETURN;
END_IF;
IF (fWinDur_h <= 0.0) OR (fWinDur_h > 24.0) THEN
    RETURN;
END_IF;
IF (fProdDur_h <= 0.0) OR (fProdDur_h > 24.0) THEN
    RETURN;
END_IF;
IF fMinGap_h < 0.0 THEN
    RETURN;
END_IF;

// 段 2｜环形结束时刻（可超 24，比较时再折回）
fWe := fWinStart_h + fWinDur_h;
fPe := fProdStart_h + fProdDur_h;

// 段 3｜重叠：生产段按 0/+24/−24 三种展开与窗口段求交取最大
// （两段都可能跨零点，只展开一侧会漏判——R148 自审修正）
fOv := 0.0;
FOR k := 0 TO 2 DO
    fOff := 0.0;
    IF k = 1 THEN
        fOff := 24.0;
    END_IF;
    IF k = 2 THEN
        fOff := -24.0;
    END_IF;
    fS1 := fProdStart_h + fOff;
    fE1 := fS1 + fProdDur_h;
    fS2 := fWinStart_h;
    fE2 := fS2 + fWinDur_h;
    fLo := fS1;
    IF fS2 > fLo THEN
        fLo := fS2;
    END_IF;
    fHi := fE1;
    IF fE2 < fHi THEN
        fHi := fE2;
    END_IF;
    IF (fHi - fLo) > fOv THEN
        fOv := fHi - fLo;
    END_IF;
END_FOR;
IF fOv < 0.0 THEN
    fOv := 0.0;
END_IF;
IF fOv > 24.0 THEN
    fOv := 24.0;
END_IF;
fOverlap_h := fOv;

// 段 4｜间隔（环形）：窗口结束到生产开始，最多折两次 24 h
fGap := fProdStart_h - fWe;
IF fGap < 0.0 THEN
    fGap := fGap + 24.0;
END_IF;
IF fGap < 0.0 THEN
    fGap := fGap + 24.0;
END_IF;
fGap_h := fGap;

// 段 5｜冲突判定与建议平移（平移取整段后移，不压缩窗口）
IF (fOv > 0.0) OR (fGap < fMinGap_h) THEN
    bConflict := TRUE;
END_IF;
IF fOv > 0.0 THEN
    fSh := fPe - fWe;
    IF fSh < 0.0 THEN
        fSh := fSh + 24.0;
    END_IF;
    IF fSh < 0.0 THEN
        fSh := fSh + 24.0;
    END_IF;
    fSuggestShift_h := fSh;
END_IF;
FC_DL_MaintWindowConflictCheck := TRUE;
END_FUNCTION
