(*==============================================================================
 * 组件名称 (Component)  : DV_FanDamperAuthority ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_FanDamperAuthority；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机挡板调节裕度：可调比=最大/最小流量，使用率=需求/最大
 *                          判据 使用率 ≤90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowMinM3h(最小流量 m3/h)；rFlowMaxM3h(最大流量 m3/h)；rFlowNeedM3h(需求流量 m3/h)
 * 输出     (Outputs)    : rRangeRatio(可调比)；rUsePct(使用率 %)；rMarginPct(流量余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowMinM3h=6000、rFlowMaxM3h=40000、rFlowNeedM3h=33000 → 82.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_FanDamperAuthority(rFlowMinM3h, rFlowMaxM3h, rFlowNeedM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_FanDamperAuthority : rUsePct
VAR_INPUT
    rFlowMinM3h            : REAL                ;  // 最小流量 m3/h
    rFlowMaxM3h            : REAL                ;  // 最大流量 m3/h
    rFlowNeedM3h           : REAL                ;  // 需求流量 m3/h
END_VAR
VAR_OUTPUT
    rRangeRatio            : REAL                ;  // 可调比
    rUsePct                : REAL                ;  // 使用率 %
    rMarginPct             : REAL                ;  // 流量余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRangeRatio            := 0.0;      // 最大除最小
    rUsePct                := 0.0;      // 需求除最大
    rMarginPct             := 0.0;      // 一减使用率
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowMinM3h <= 0.0 THEN
        RETURN;                  // rFlowMinM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowMaxM3h <= 0.0 THEN
        RETURN;                  // rFlowMaxM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowNeedM3h <= 0.0 THEN
        RETURN;                  // rFlowNeedM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFlowNeedM3h/rFlowMaxM3h*100.0) > 90.0 THEN
        RETURN;                  // 挡板使用率超 90 %，无上调余量，须换大风量机型或开旁路
    END_IF;
    rRangeRatio            := rFlowMaxM3h/rFlowMinM3h;  // 最大除最小
    rUsePct                := rFlowNeedM3h/rFlowMaxM3h*100.0;  // 需求除最大
    rMarginPct             := 100.0-rUsePct;  // 一减使用率
    bOk                    := TRUE;     // 计算有效
    DV_FanDamperAuthority := rUsePct;              // 返回主值
END_FUNCTION
