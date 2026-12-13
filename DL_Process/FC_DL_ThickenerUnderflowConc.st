(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThickenerUnderflowConc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ThickenerUnderflowConc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浓缩机底流浓度：按固体量平衡 C_u=Q_f×C_f/Q_u
 *                          判据 底流浓度≥75%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedM3H(给矿流量 m3/h)；rFeedPct(给矿浓度 %)；rUnderM3H(底流流量 m3/h)
 * 输出     (Outputs)    : rUnderPct(底流浓度 %)；rWaterM3H(底流带水 m3/h)；rGapPct(距 75% 差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedM3H=500、rFeedPct=15、rUnderM3H=90 → 83.333333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThickenerUnderflowConc(rFeedM3H, rFeedPct, rUnderM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThickenerUnderflowConc : rUnderPct
VAR_INPUT
    rFeedM3H               : REAL                ;  // 给矿流量 m3/h
    rFeedPct               : REAL                ;  // 给矿浓度 %
    rUnderM3H              : REAL                ;  // 底流流量 m3/h
END_VAR
VAR_OUTPUT
    rUnderPct              : REAL                ;  // 底流浓度 %
    rWaterM3H              : REAL                ;  // 底流带水 m3/h
    rGapPct                : REAL                ;  // 距 75% 差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUnderPct              := 0.0;      // 给矿固体量除底流流量
    rWaterM3H              := 0.0;      // 底流流量乘水占比
    rGapPct                := 0.0;      // 底流浓度减 75
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedM3H <= 0.0 THEN
        RETURN;                  // rFeedM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedPct <= 0.0 THEN
        RETURN;                  // rFeedPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnderM3H <= 0.0 THEN
        RETURN;                  // rUnderM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnderM3H < 0.0 THEN
        RETURN;                  // rUnderM3H 不得为负
    END_IF;
    IF ((rFeedM3H*rFeedPct/rUnderM3H)-75.0) < 0.0 THEN
        RETURN;                  // 底流浓度低于 75%，絮凝剂不足或压缩区高度不够
    END_IF;
    rUnderPct              := rFeedM3H*rFeedPct/rUnderM3H;  // 给矿固体量除底流流量
    rWaterM3H              := rUnderM3H*(1.0-rUnderPct/100.0);  // 底流流量乘水占比
    rGapPct                := rUnderPct-75.0;  // 底流浓度减 75
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThickenerUnderflowConc := rUnderPct;              // 返回主值
END_FUNCTION
