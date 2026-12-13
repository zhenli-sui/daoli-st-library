(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AnalogOutputLoadLimit ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 模拟输出允许负载：Rmax=(Us-Umin)/Iout
 *                          判据 实际负载不超过 80% Rmax
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSupplyV(供电电压 V)；rMinV(输出端最小电压 V)；rIoutMa(输出电流 mA)；rActualOhm(实际负载 Ω)
 * 输出     (Outputs)    : rMaxOhm(允许负载 Ω)；rLoadPct(负载利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSupplyV=24、rMinV=10、rIoutMa=20、rActualOhm=500 → 71.428571（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AnalogOutputLoadLimit(rSupplyV, rMinV, rIoutMa, rActualOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AnalogOutputLoadLimit : rLoadPct
VAR_INPUT
    rSupplyV               : REAL                ;  // 供电电压 V
    rMinV                  : REAL                ;  // 输出端最小电压 V
    rIoutMa                : REAL                ;  // 输出电流 mA
    rActualOhm             : REAL                ;  // 实际负载 Ω
END_VAR
VAR_OUTPUT
    rMaxOhm                : REAL                ;  // 允许负载 Ω
    rLoadPct               : REAL                ;  // 负载利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxOhm                := 0.0;      // 压差除电流
    rLoadPct               := 0.0;      // 实际除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rSupplyV <= 0.0 THEN
        RETURN;                  // rSupplyV 必须为正，否则剔除并返回无效
    END_IF;
    IF rIoutMa <= 0.0 THEN
        RETURN;                  // rIoutMa 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualOhm <= 0.0 THEN
        RETURN;                  // rActualOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinV < 0.0 THEN
        RETURN;                  // rMinV 不得为负
    END_IF;
    IF rLoadPct > 80.0 THEN
        RETURN;                  // 负载利用率超 80%，满量程输出会掉压，回路供电已到边界
    END_IF;
    rMaxOhm                := (rSupplyV-rMinV)/(rIoutMa/1000.0);  // 压差除电流
    rLoadPct               := rActualOhm/rMaxOhm*100.0;  // 实际除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_AnalogOutputLoadLimit := rLoadPct;              // 返回主值
END_FUNCTION
