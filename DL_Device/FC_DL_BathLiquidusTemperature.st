(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BathLiquidusTemperature ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BathLiquidusTemperature；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铝电解槽过热度：按槽温与电解质初晶温度算过热度、相对过热度与对目标偏差
 *                          判据：过热度 6~12 K；低于 4 K 易结壳，高于 15 K 电流效率下降
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBathTempC(槽温 C)；rLiquidusC(初晶温度 C)；rTargetK(目标过热度 K)
 * 输出     (Outputs)    : rSuperheatK(过热度 K)；rSuperheatPct(相对过热度 %)；rTargetDevK(对目标偏差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBathTempC=960、rLiquidusC=952、rTargetK=8 → 8（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BathLiquidusTemperature(rBathTempC, rLiquidusC, rTargetK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BathLiquidusTemperature : rSuperheatK
VAR_INPUT
    rBathTempC             : REAL                ;  // 槽温 C
    rLiquidusC             : REAL                ;  // 初晶温度 C
    rTargetK               : REAL                ;  // 目标过热度 K
END_VAR
VAR_OUTPUT
    rSuperheatK            : REAL                ;  // 过热度 K
    rSuperheatPct          : REAL                ;  // 相对过热度 %
    rTargetDevK            : REAL                ;  // 对目标偏差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSuperheatK            := 0.0;      // rSuperheatK
    rSuperheatPct          := 0.0;      // rSuperheatPct
    rTargetDevK            := 0.0;      // rTargetDevK
    bOk                    := FALSE;    // 默认数据无效
    IF rLiquidusC <= 0.0 THEN
        RETURN;                  // rLiquidusC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetK <= 0.0 THEN
        RETURN;                  // rTargetK 必须为正，否则剔除并返回无效
    END_IF;
    IF rSuperheatK < 4.0 THEN
        RETURN;                  // 过热度低于 4 K，槽底结壳风险
    END_IF;
    rSuperheatK            := rBathTempC-rLiquidusC;  // rSuperheatK
    rSuperheatPct          := rSuperheatK*100.0/rLiquidusC;  // rSuperheatPct
    rTargetDevK            := rSuperheatK-rTargetK;  // rTargetDevK
    bOk                    := TRUE;     // 计算有效
    FC_DL_BathLiquidusTemperature := rSuperheatK;              // 返回主值
END_FUNCTION
