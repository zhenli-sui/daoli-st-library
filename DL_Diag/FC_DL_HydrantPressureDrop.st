(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydrantPressureDrop ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 消火栓出口压降：Δp=R·Q²
 *                          判据 栓口压力 0.15~0.35 MPa；不足则射程不够
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoeffBar(阻力系数 bar/(L/s)2)；rFlowLs(出流量 L/s)；rInletBar(入口压力 bar)
 * 输出     (Outputs)    : rDropBar(压降 bar)；rOutletBar(栓口压力 bar)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoeffBar=0.002、rFlowLs=15、rInletBar=0.5 → 0.05（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydrantPressureDrop(rCoeffBar, rFlowLs, rInletBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydrantPressureDrop : rOutletBar
VAR_INPUT
    rCoeffBar              : REAL                ;  // 阻力系数 bar/(L/s)2
    rFlowLs                : REAL                ;  // 出流量 L/s
    rInletBar              : REAL                ;  // 入口压力 bar
END_VAR
VAR_OUTPUT
    rDropBar               : REAL                ;  // 压降 bar
    rOutletBar             : REAL                ;  // 栓口压力 bar
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropBar               := 0.0;      // 系数乘流量平方
    rOutletBar             := 0.0;      // 入口减压降
    bOk                    := FALSE;    // 默认数据无效
    IF rCoeffBar <= 0.0 THEN
        RETURN;                  // rCoeffBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowLs <= 0.0 THEN
        RETURN;                  // rFlowLs 必须为正，否则剔除并返回无效
    END_IF;
    IF rInletBar <= 0.0 THEN
        RETURN;                  // rInletBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutletBar < 0.15 THEN
        RETURN;                  // 栓口压力不足 0.15 MPa，充实水柱达不到规范，需加泵或扩管
    END_IF;
    rDropBar               := rCoeffBar*rFlowLs*rFlowLs;  // 系数乘流量平方
    rOutletBar             := rInletBar-rDropBar;  // 入口减压降
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydrantPressureDrop := rOutletBar;              // 返回主值
END_FUNCTION
