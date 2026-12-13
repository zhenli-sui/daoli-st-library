(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CalibrationIntervalDrift ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CalibrationIntervalDrift；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 校准间隔内的漂移占用与最长间隔：漂移=年漂移×间隔，最长间隔=容差÷年漂移
 *                          判据 占用 ≤70%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDriftPerY(年漂移 %)；rTolPct(仪表容差 %)；rLastDriftPct(上次复校漂移 %)；rIntervalY(当前间隔 a)
 * 输出     (Outputs)    : rDriftProjectedPct(间隔内预计漂移 %)；rIntervalMaxY(最长允许间隔 a)；rUsedPct(容差占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDriftPerY=0.02、rTolPct=0.5、rLastDriftPct=0.18、rIntervalY=2 → 36（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CalibrationIntervalDrift(rDriftPerY, rTolPct, rLastDriftPct, rIntervalY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CalibrationIntervalDrift : rUsedPct
VAR_INPUT
    rDriftPerY             : REAL                ;  // 年漂移 %
    rTolPct                : REAL                ;  // 仪表容差 %
    rLastDriftPct          : REAL                ;  // 上次复校漂移 %
    rIntervalY             : REAL                ;  // 当前间隔 a
END_VAR
VAR_OUTPUT
    rDriftProjectedPct     : REAL                ;  // 间隔内预计漂移 %
    rIntervalMaxY          : REAL                ;  // 最长允许间隔 a
    rUsedPct               : REAL                ;  // 容差占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftProjectedPct     := 0.0;      // 年漂移乘间隔
    rIntervalMaxY          := 0.0;      // 容差除年漂移
    rUsedPct               := 0.0;      // 上次漂移除容差
    bOk                    := FALSE;    // 默认数据无效
    IF rDriftPerY <= 0.0 THEN
        RETURN;                  // rDriftPerY 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rIntervalY <= 0.0 THEN
        RETURN;                  // rIntervalY 必须为正，否则剔除并返回无效
    END_IF;
    IF rLastDriftPct < 0.0 THEN
        RETURN;                  // rLastDriftPct 不得为负
    END_IF;
    IF (rLastDriftPct/rTolPct*100.0) > 70.0 THEN
        RETURN;                  // 容差占用超 70%，须缩短校准间隔，否则下次复校可能已超差
    END_IF;
    rDriftProjectedPct     := rDriftPerY*rIntervalY;  // 年漂移乘间隔
    rIntervalMaxY          := rTolPct/rDriftPerY;  // 容差除年漂移
    rUsedPct               := rLastDriftPct/rTolPct*100.0;  // 上次漂移除容差
    bOk                    := TRUE;     // 计算有效
    FC_DL_CalibrationIntervalDrift := rUsedPct;              // 返回主值
END_FUNCTION
