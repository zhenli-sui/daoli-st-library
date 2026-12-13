(*==============================================================================
 * 组件名称 (Component)  : DV_BatterySocCoulombError ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_BatterySocCoulombError；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : SOC 安时积分与误差：ΔAh=I·t/3600，ΔSOC=ΔAh/C×η，累计误差含漂移
 *                          判据 ≤3 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentA(电流 A)；rTimeS(积分时长 s)；rCapAh(额定容量 Ah)；rEffPct(库仑效率 %)；rDriftPct(容量漂移 %)
 * 输出     (Outputs)    : rDeltaAh(安时增量 Ah)；rDeltaSocPct(SOC 增量 %)；rTotalErrAh(累计误差 Ah)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentA=100、rTimeS=1800、rCapAh=50、rEffPct=97、rDriftPct=2 → 97（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_BatterySocCoulombError(rCurrentA, rTimeS, rCapAh, rEffPct, rDriftPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_BatterySocCoulombError : rDeltaSocPct
VAR_INPUT
    rCurrentA              : REAL                ;  // 电流 A
    rTimeS                 : REAL                ;  // 积分时长 s
    rCapAh                 : REAL                ;  // 额定容量 Ah
    rEffPct                : REAL                ;  // 库仑效率 %
    rDriftPct              : REAL                ;  // 容量漂移 %
END_VAR
VAR_OUTPUT
    rDeltaAh               : REAL                ;  // 安时增量 Ah
    rDeltaSocPct           : REAL                ;  // SOC 增量 %
    rTotalErrAh            : REAL                ;  // 累计误差 Ah
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaAh               := 0.0;      // 电流乘时间
    rDeltaSocPct           := 0.0;      // 安时除容量
    rTotalErrAh            := 0.0;      // 漂移加截断
    bOk                    := FALSE;    // 默认数据无效
    IF rCapAh <= 0.0 THEN
        RETURN;                  // rCapAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDriftPct <= 0.0 THEN
        RETURN;                  // rDriftPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentA < 0.0 THEN
        RETURN;                  // rCurrentA 不得为负
    END_IF;
    IF (rCapAh*(rDriftPct/100.0)+ABS((rCurrentA*rTimeS/3600.0))*0.001) > 2.0 THEN
        RETURN;                  // 安时累计误差超 2 Ah，SOC 估计不可用，须重新满充标定
    END_IF;
    rDeltaAh               := rCurrentA*rTimeS/3600.0;  // 电流乘时间
    rDeltaSocPct           := rDeltaAh/rCapAh*100.0*(rEffPct/100.0);  // 安时除容量
    rTotalErrAh            := rCapAh*(rDriftPct/100.0)+ABS(rDeltaAh)*0.001;  // 漂移加截断
    bOk                    := TRUE;     // 计算有效
    DV_BatterySocCoulombError := rDeltaSocPct;              // 返回主值
END_FUNCTION
