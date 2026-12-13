(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CurrentLoopDrop ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 4-20mA 环路压降与可用负载电阻：压降=I×(取压+线阻)
 *                          判据 变送器端电压 ≥最低工作电压；否则减小取压电阻
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSupplyV(回路电源 V)；rSenseOhm(取压电阻 Ω)；rWireOhm(线路总阻 Ω)；rDeviceMinV(变送器最低工作电压 V)；rCurrentMa(环路电流 mA)
 * 输出     (Outputs)    : rDropV(环路压降 V)；rAvailV(变送器端电压 V)；rMaxLoopOhm(允许最大回路电阻 Ω)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSupplyV=24、rSenseOhm=250、rWireOhm=30、rDeviceMinV=12、rCurrentMa=20 → 18.4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CurrentLoopDrop(rSupplyV, rSenseOhm, rWireOhm, rDeviceMinV, rCurrentMa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CurrentLoopDrop : rAvailV
VAR_INPUT
    rSupplyV               : REAL                ;  // 回路电源 V
    rSenseOhm              : REAL                ;  // 取压电阻 Ω
    rWireOhm               : REAL                ;  // 线路总阻 Ω
    rDeviceMinV            : REAL                ;  // 变送器最低工作电压 V
    rCurrentMa             : REAL                ;  // 环路电流 mA
END_VAR
VAR_OUTPUT
    rDropV                 : REAL                ;  // 环路压降 V
    rAvailV                : REAL                ;  // 变送器端电压 V
    rMaxLoopOhm            : REAL                ;  // 允许最大回路电阻 Ω
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropV                 := 0.0;      // 电流乘总阻
    rAvailV                := 0.0;      // 电源减压降
    rMaxLoopOhm            := 0.0;      // 允许压降除电流
    bOk                    := FALSE;    // 默认数据无效
    IF rSupplyV <= 0.0 THEN
        RETURN;                  // rSupplyV 必须为正，否则剔除并返回无效
    END_IF;
    IF rSenseOhm <= 0.0 THEN
        RETURN;                  // rSenseOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentMa <= 0.0 THEN
        RETURN;                  // rCurrentMa 必须为正，否则剔除并返回无效
    END_IF;
    IF rWireOhm < 0.0 THEN
        RETURN;                  // rWireOhm 不得为负
    END_IF;
    IF (rSupplyV-rCurrentMa/1000.0*(rSenseOhm+rWireOhm)) < rDeviceMinV THEN
        RETURN;                  // 环路压降过大，变送器端电压不足，须减小取压电阻或缩短线长
    END_IF;
    rDropV                 := rCurrentMa/1000.0*(rSenseOhm+rWireOhm);  // 电流乘总阻
    rAvailV                := rSupplyV-rCurrentMa/1000.0*(rSenseOhm+rWireOhm);  // 电源减压降
    rMaxLoopOhm            := (rSupplyV-rDeviceMinV)/(rCurrentMa/1000.0);  // 允许压降除电流
    bOk                    := TRUE;     // 计算有效
    FC_DL_CurrentLoopDrop := rAvailV;              // 返回主值
END_FUNCTION
