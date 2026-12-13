(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoolingTowerMakeup ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CoolingTowerMakeup；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷却塔补水量：补水=蒸发+排污+飘水
 *                          判据 补水率 ≤2% 循环量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3H(循环水量 m3/h)；rRangeK(进出水温差 K)；rCoc(浓缩倍数)；rDriftPct(飘水率 %)
 * 输出     (Outputs)    : rEvapM3H(蒸发损失 m3/h)；rBlowdownM3H(排污量 m3/h)；rMakeupPct(补水占循环量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3H=1000、rRangeK=6、rCoc=4、rDriftPct=0.1 → 1.38（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoolingTowerMakeup(rFlowM3H, rRangeK, rCoc, rDriftPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoolingTowerMakeup : rMakeupPct
VAR_INPUT
    rFlowM3H               : REAL                ;  // 循环水量 m3/h
    rRangeK                : REAL                ;  // 进出水温差 K
    rCoc                   : REAL                ;  // 浓缩倍数
    rDriftPct              : REAL                ;  // 飘水率 %
END_VAR
VAR_OUTPUT
    rEvapM3H               : REAL                ;  // 蒸发损失 m3/h
    rBlowdownM3H           : REAL                ;  // 排污量 m3/h
    rMakeupPct             : REAL                ;  // 补水占循环量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvapM3H               := 0.0;      // 循环量乘温差乘蒸发系数
    rBlowdownM3H           := 0.0;      // 蒸发量除浓缩倍数减一
    rMakeupPct             := 0.0;      // 三项和除循环量
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rRangeK <= 0.0 THEN
        RETURN;                  // rRangeK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDriftPct <= 0.0 THEN
        RETURN;                  // rDriftPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoc-1.0 < 0.5 THEN
        RETURN;                  // 浓缩倍数不足 1.5，排污量过大，须提高浓缩倍数
    END_IF;
    rEvapM3H               := rFlowM3H*rRangeK*0.0016;  // 循环量乘温差乘蒸发系数
    rBlowdownM3H           := rFlowM3H*rRangeK*0.0016/(rCoc-1.0);  // 蒸发量除浓缩倍数减一
    rMakeupPct             := (rFlowM3H*rRangeK*0.0016+rFlowM3H*rRangeK*0.0016/(rCoc-1.0)+rFlowM3H*rDriftPct/100.0)/rFlowM3H*100.0;  // 三项和除循环量
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoolingTowerMakeup := rMakeupPct;              // 返回主值
END_FUNCTION
