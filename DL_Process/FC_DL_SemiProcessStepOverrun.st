(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiProcessStepOverrun
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·工艺监控
 * 功能 (Function)       :
 *   工艺步时超时判定：把本步实测步时与历史 P95 比，超过容差即判超时，并给出超出秒数。
 *   为什么对着 P95 而不是配方步时：配方步时是理想值，实际每台机都有 10~20 % 的固有偏差；
 *   对着配方判会天天报警，对着历史 P95 判才抓得到“今天这台慢了”。
 *   P95 由上层按同配方同机台滚动统计后传入，本件不做统计，避免状态耦合。
 *   典型病灶：抽真空慢（腔体漏）、加热慢（灯管衰减）、传片慢（机械手皮带松）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；SEMI E10（设备时间口径）、SEMI E79（OEE 定义）、IRDS 工艺控制章节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : fHistP95S≤0 返回 FALSE；超时 = 实测 > P95×(1+tol%)
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fStepS        : REAL                     ｜ 本步实测步时 s
// [IN  ] fHistP95S     : REAL                     ｜ 历史 P95 步时 s（>0）
// [IN  ] fTolPct       : REAL                     ｜ 容差 %（典型 15）
// [OUT ] fRatio        : REAL                     ｜ 实测/P95 比值
// [OUT ] fExcessS      : REAL                     ｜ 超出秒数（未超为 0）
// [OUT ] bOverrun      : BOOL                     ｜ 判定超时
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: ratio = step/P95；overrun = ratio > 1+tol/100
// 调用示例 / usage:
//   bOk := FC_DL_SemiProcessStepOverrun(fStepS := 48.0, fHistP95S := 36.0, fTolPct := 15.0,
//            fRatio => fR, fExcessS => fE, bOverrun => bO, bOk => bV);
//   // 48/36 = 1.33 > 1.15 → 超时 12 s，查抽真空段
// 扫描周期 / scan:  每步结束时调用一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiProcessStepOverrun : BOOL
VAR_INPUT
    fStepS         : REAL;
    fHistP95S      : REAL;
    fTolPct        : REAL;
END_VAR
VAR_OUTPUT
    fRatio         : REAL;
    fExcessS       : REAL;
    bOverrun       : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fRatio := 0.0; fExcessS := 0.0; bOverrun := FALSE;
IF (fStepS <= 0.0) OR (fStepS > 86400.0) OR (fHistP95S <= 0.0) THEN
    FC_DL_SemiProcessStepOverrun := FALSE;
    RETURN;
END_IF;
IF (fTolPct < 0.0) OR (fTolPct > 100.0) THEN
    FC_DL_SemiProcessStepOverrun := FALSE;
    RETURN;
END_IF;

fRatio := fStepS / fHistP95S;
IF fRatio > (1.0 + fTolPct / 100.0) THEN
    bOverrun := TRUE;
    fExcessS := fStepS - fHistP95S;
END_IF;

bOk := TRUE;
FC_DL_SemiProcessStepOverrun := bOk;
END_FUNCTION
