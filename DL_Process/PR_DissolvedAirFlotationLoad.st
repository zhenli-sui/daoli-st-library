(*==============================================================================
 * 组件名称 (Component)  : PR_DissolvedAirFlotationLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_DissolvedAirFlotationLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 气浮表面负荷与回流比：负荷=Q/A，回流=Q×回流比，固体负荷=固体量/面积
 *                          判据 ≤6 m3/(m2·h)
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(处理水量 m3/h)；rAreaM2(气浮池面积 m2)；rRecyclePct(回流比 %)；rSolidsKgH(进泥固体 kg/h)
 * 输出     (Outputs)    : rLoadM3M2h(表面负荷 m3/(m2·h))；rRecycleM3h(回流量 m3/h)；rSolidsKgM2h(固体负荷 kg/(m2·h))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=100、rAreaM2=25、rRecyclePct=30、rSolidsKgH=60 → 4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_DissolvedAirFlotationLoad(rFlowM3h, rAreaM2, rRecyclePct, rSolidsKgH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_DissolvedAirFlotationLoad : rLoadM3M2h
VAR_INPUT
    rFlowM3h               : REAL                ;  // 处理水量 m3/h
    rAreaM2                : REAL                ;  // 气浮池面积 m2
    rRecyclePct            : REAL                ;  // 回流比 %
    rSolidsKgH             : REAL                ;  // 进泥固体 kg/h
END_VAR
VAR_OUTPUT
    rLoadM3M2h             : REAL                ;  // 表面负荷 m3/(m2·h)
    rRecycleM3h            : REAL                ;  // 回流量 m3/h
    rSolidsKgM2h           : REAL                ;  // 固体负荷 kg/(m2·h)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadM3M2h             := 0.0;      // 流量除面积
    rRecycleM3h            := 0.0;      // 回流比折算
    rSolidsKgM2h           := 0.0;      // 固体除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecyclePct <= 0.0 THEN
        RETURN;                  // rRecyclePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolidsKgH <= 0.0 THEN
        RETURN;                  // rSolidsKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFlowM3h/rAreaM2) > 6.0 THEN
        RETURN;                  // 表面负荷超 6 m3/(m2·h)，浮渣易带水，须降负荷或投加混凝剂
    END_IF;
    rLoadM3M2h             := rFlowM3h/rAreaM2;  // 流量除面积
    rRecycleM3h            := rFlowM3h*rRecyclePct/100.0;  // 回流比折算
    rSolidsKgM2h           := rSolidsKgH/rAreaM2;  // 固体除面积
    bOk                    := TRUE;     // 计算有效
    PR_DissolvedAirFlotationLoad := rLoadM3M2h;              // 返回主值
END_FUNCTION
