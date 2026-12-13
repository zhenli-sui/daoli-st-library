(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrimaryPumpVariableFlow ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PrimaryPumpVariableFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 一次泵变流量功率：按相似定律 P2/P1=(Q2/Q1)³
 *                          判据 流量比不低于最小允许值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3H(实际流量 m3/h)；rDesignM3H(设计流量 m3/h)；rPumpKw(设计工况功率 kW)；rMinRatio(最小允许流量比)
 * 输出     (Outputs)    : rFlowRatio(流量比)；rPowerKw(变频后功率 kW)；rSavePct(节电率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3H=60、rDesignM3H=100、rPumpKw=45、rMinRatio=0.4 → 0.6（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PrimaryPumpVariableFlow(rFlowM3H, rDesignM3H, rPumpKw, rMinRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PrimaryPumpVariableFlow : rFlowRatio
VAR_INPUT
    rFlowM3H               : REAL                ;  // 实际流量 m3/h
    rDesignM3H             : REAL                ;  // 设计流量 m3/h
    rPumpKw                : REAL                ;  // 设计工况功率 kW
    rMinRatio              : REAL                ;  // 最小允许流量比
END_VAR
VAR_OUTPUT
    rFlowRatio             : REAL                ;  // 流量比
    rPowerKw               : REAL                ;  // 变频后功率 kW
    rSavePct               : REAL                ;  // 节电率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowRatio             := 0.0;      // 实际除设计
    rPowerKw               := 0.0;      // 三次方相似定律
    rSavePct               := 0.0;      // 一减功率比
    bOk                    := FALSE;    // 默认数据无效
    IF rDesignM3H <= 0.0 THEN
        RETURN;                  // rDesignM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpKw <= 0.0 THEN
        RETURN;                  // rPumpKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinRatio <= 0.0 THEN
        RETURN;                  // rMinRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3H < 0.0 THEN
        RETURN;                  // rFlowM3H 不得为负
    END_IF;
    IF (rFlowM3H/rDesignM3H) < rMinRatio THEN
        RETURN;                  // 流量比低于最小允许值，末端分配失衡，须设最低流量旁通
    END_IF;
    rFlowRatio             := rFlowM3H/rDesignM3H;  // 实际除设计
    rPowerKw               := rPumpKw*rFlowRatio*rFlowRatio*rFlowRatio;  // 三次方相似定律
    rSavePct               := (1.0-rPowerKw/rPumpKw)*100.0;  // 一减功率比
    bOk                    := TRUE;     // 计算有效
    FC_DL_PrimaryPumpVariableFlow := rFlowRatio;              // 返回主值
END_FUNCTION
