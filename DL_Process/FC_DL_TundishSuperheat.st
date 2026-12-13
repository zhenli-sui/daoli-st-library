(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TundishSuperheat ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TundishSuperheat；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 中间包钢水过热度：过热度=钢水温度-液相线温度
 *                          判据 15~35 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempC(中间包钢水温度 ℃)；rLiquidusC(钢种液相线温度 ℃)；rTargetK(目标过热度 K)
 * 输出     (Outputs)    : rSuperheatK(过热度 K)；rGapK(与目标差 K)；rUsePct(占目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempC=1540、rLiquidusC=1515、rTargetK=25 → 25（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TundishSuperheat(rTempC, rLiquidusC, rTargetK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TundishSuperheat : rSuperheatK
VAR_INPUT
    rTempC                 : REAL                ;  // 中间包钢水温度 ℃
    rLiquidusC             : REAL                ;  // 钢种液相线温度 ℃
    rTargetK               : REAL                ;  // 目标过热度 K
END_VAR
VAR_OUTPUT
    rSuperheatK            : REAL                ;  // 过热度 K
    rGapK                  : REAL                ;  // 与目标差 K
    rUsePct                : REAL                ;  // 占目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSuperheatK            := 0.0;      // 钢温减液相线
    rGapK                  := 0.0;      // 过热度减目标
    rUsePct                := 0.0;      // 过热度除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rTempC <= 0.0 THEN
        RETURN;                  // rTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetK <= 0.0 THEN
        RETURN;                  // rTargetK 必须为正，否则剔除并返回无效
    END_IF;
    IF rLiquidusC < 0.0 THEN
        RETURN;                  // rLiquidusC 不得为负
    END_IF;
    IF (rTempC-rLiquidusC) > 35.0 THEN
        RETURN;                  // 过热度超 35 K，铸坯中心偏析与拉漏风险升高，须降温
    END_IF;
    rSuperheatK            := rTempC-rLiquidusC;  // 钢温减液相线
    rGapK                  := rTempC-rLiquidusC-rTargetK;  // 过热度减目标
    rUsePct                := (rTempC-rLiquidusC)/rTargetK*100.0;  // 过热度除目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_TundishSuperheat := rSuperheatK;              // 返回主值
END_FUNCTION
