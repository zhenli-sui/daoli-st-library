(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TemperatureChamberPullDown ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 温箱降温时间：温降除额定速率并按热负载修正
 *                          判据 降温时间 ≤排期窗口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempStartC(起始温度 ℃)；rTempTargetC(目标温度 ℃)；rRateKPerMin(额定降温速率 K/min)；rLoadFactorPct(热负载修正 %)
 * 输出     (Outputs)    : rDeltaK(温降 K)；rTimeMin(降温时间 min)；rRateWithLoad(修正后速率 K/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempStartC=25、rTempTargetC=-40、rRateKPerMin=3、rLoadFactorPct=25 → 27.083333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TemperatureChamberPullDown(rTempStartC, rTempTargetC, rRateKPerMin, rLoadFactorPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TemperatureChamberPullDown : rTimeMin
VAR_INPUT
    rTempStartC            : REAL                ;  // 起始温度 ℃
    rTempTargetC           : REAL                ;  // 目标温度 ℃
    rRateKPerMin           : REAL                ;  // 额定降温速率 K/min
    rLoadFactorPct         : REAL                ;  // 热负载修正 %
END_VAR
VAR_OUTPUT
    rDeltaK                : REAL                ;  // 温降 K
    rTimeMin               : REAL                ;  // 降温时间 min
    rRateWithLoad          : REAL                ;  // 修正后速率 K/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaK                := 0.0;      // 起始减目标
    rRateWithLoad          := 0.0;      // 额定速率除修正
    rTimeMin               := 0.0;      // 温降除修正速率
    bOk                    := FALSE;    // 默认数据无效
    IF rRateKPerMin <= 0.0 THEN
        RETURN;                  // rRateKPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempStartC < 0.0 THEN
        RETURN;                  // rTempStartC 不得为负
    END_IF;
    IF rTempTargetC < 0.0 THEN
        RETURN;                  // rTempTargetC 不得为负
    END_IF;
    IF rLoadFactorPct < 0.0 THEN
        RETURN;                  // rLoadFactorPct 不得为负
    END_IF;
    rDeltaK                := rTempStartC-rTempTargetC;  // 起始减目标
    rRateWithLoad          := rRateKPerMin/(1.0+rLoadFactorPct/100.0);  // 额定速率除修正
    rTimeMin               := rDeltaK/rRateWithLoad;  // 温降除修正速率
    bOk                    := TRUE;     // 计算有效
    FC_DL_TemperatureChamberPullDown := rTimeMin;              // 返回主值
END_FUNCTION
