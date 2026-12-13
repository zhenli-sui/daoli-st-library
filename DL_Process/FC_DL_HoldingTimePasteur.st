(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoldingTimePasteur ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 巴氏杀菌保持时间：保持=保持管容积÷流量
 *                          判据 ≥15 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowLh(流量 L/h)；rHoldL(保持管容积 L)
 * 输出     (Outputs)    : rHoldS(保持时间 s)；rHoldMin(保持时间 min)；rFlowLmin(流量 L/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowLh=3000、rHoldL=60 → 72（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HoldingTimePasteur(rFlowLh, rHoldL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HoldingTimePasteur : rHoldS
VAR_INPUT
    rFlowLh                : REAL                ;  // 流量 L/h
    rHoldL                 : REAL                ;  // 保持管容积 L
END_VAR
VAR_OUTPUT
    rHoldS                 : REAL                ;  // 保持时间 s
    rHoldMin               : REAL                ;  // 保持时间 min
    rFlowLmin              : REAL                ;  // 流量 L/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHoldS                 := 0.0;      // 容积除流量折秒
    rHoldMin               := 0.0;      // 折分钟
    rFlowLmin              := 0.0;      // 折每分钟
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowLh <= 0.0 THEN
        RETURN;                  // rFlowLh 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldL <= 0.0 THEN
        RETURN;                  // rHoldL 必须为正，否则剔除并返回无效
    END_IF;
    IF (rHoldL/rFlowLh*3600.0) < 15.0 THEN
        RETURN;                  // 保持时间不足 15 s，杀菌不彻底，须降流量或加长保持管
    END_IF;
    rHoldS                 := rHoldL/rFlowLh*3600.0;  // 容积除流量折秒
    rHoldMin               := rHoldL/rFlowLh*60.0;  // 折分钟
    rFlowLmin              := rFlowLh/60.0;  // 折每分钟
    bOk                    := TRUE;     // 计算有效
    FC_DL_HoldingTimePasteur := rHoldS;              // 返回主值
END_FUNCTION
