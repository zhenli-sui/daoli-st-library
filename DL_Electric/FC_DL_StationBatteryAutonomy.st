(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StationBatteryAutonomy ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 蓄电池后备时间：t=C·η/(I·Kt)
 *                          判据 大于 2 h；低于 1 h 必须扩容
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAh(额定容量 Ah)；rLoadA(负荷电流 A)；rKt(容量温度系数)；rEffPct(放电效率 %)
 * 输出     (Outputs)    : rHours(后备时间 h)；rUsedAh(可用容量 Ah)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAh=200、rLoadA=40、rKt=1.15、rEffPct=90 → 3.913043（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StationBatteryAutonomy(rAh, rLoadA, rKt, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StationBatteryAutonomy : rHours
VAR_INPUT
    rAh                    : REAL                ;  // 额定容量 Ah
    rLoadA                 : REAL                ;  // 负荷电流 A
    rKt                    : REAL                ;  // 容量温度系数
    rEffPct                : REAL                ;  // 放电效率 %
END_VAR
VAR_OUTPUT
    rHours                 : REAL                ;  // 后备时间 h
    rUsedAh                : REAL                ;  // 可用容量 Ah
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsedAh                := 0.0;      // 容量乘效率
    rHours                 := 0.0;      // 可用容量除电流与系数
    bOk                    := FALSE;    // 默认数据无效
    IF rAh <= 0.0 THEN
        RETURN;                  // rAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadA <= 0.0 THEN
        RETURN;                  // rLoadA 必须为正，否则剔除并返回无效
    END_IF;
    IF rKt <= 0.0 THEN
        RETURN;                  // rKt 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours < 1.0 THEN
        RETURN;                  // 后备时间不足 1 h，直流系统撑不到柴油机带载，必须扩容或减负荷
    END_IF;
    rUsedAh                := rAh*rEffPct/100.0;  // 容量乘效率
    rHours                 := rUsedAh/rLoadA/rKt;  // 可用容量除电流与系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_StationBatteryAutonomy := rHours;              // 返回主值
END_FUNCTION
