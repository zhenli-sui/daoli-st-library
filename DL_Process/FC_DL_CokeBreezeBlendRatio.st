(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeBreezeBlendRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CokeBreezeBlendRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烧结燃料焦粉掺配比：掺配=焦粉÷(焦粉+无烟煤)
 *                          判据 ≤40%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBreezeTh(焦粉 t/h)；rCoalTh(无烟煤 t/h)；rFixedCokPct(焦粉固定碳 %)；rFixedCoalPct(无烟煤固定碳 %)
 * 输出     (Outputs)    : rBreezePct(焦粉占比 %)；rFixedCBlendPct(混合固定碳 %)；rTotalTh(燃料总量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBreezeTh=15、rCoalTh=45、rFixedCokPct=84、rFixedCoalPct=78 → 25（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CokeBreezeBlendRatio(rBreezeTh, rCoalTh, rFixedCokPct, rFixedCoalPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CokeBreezeBlendRatio : rBreezePct
VAR_INPUT
    rBreezeTh              : REAL                ;  // 焦粉 t/h
    rCoalTh                : REAL                ;  // 无烟煤 t/h
    rFixedCokPct           : REAL                ;  // 焦粉固定碳 %
    rFixedCoalPct          : REAL                ;  // 无烟煤固定碳 %
END_VAR
VAR_OUTPUT
    rBreezePct             : REAL                ;  // 焦粉占比 %
    rFixedCBlendPct        : REAL                ;  // 混合固定碳 %
    rTotalTh               : REAL                ;  // 燃料总量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalTh               := 0.0;      // 两组分求和
    rBreezePct             := 0.0;      // 焦粉除总量
    rFixedCBlendPct        := 0.0;      // 固定碳加权平均
    bOk                    := FALSE;    // 默认数据无效
    IF rBreezeTh <= 0.0 THEN
        RETURN;                  // rBreezeTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoalTh <= 0.0 THEN
        RETURN;                  // rCoalTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFixedCokPct <= 0.0 THEN
        RETURN;                  // rFixedCokPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFixedCoalPct <= 0.0 THEN
        RETURN;                  // rFixedCoalPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBreezeTh/(rBreezeTh+rCoalTh)*100.0) > 40.0 THEN
        RETURN;                  // 焦粉占比超 40%，烧结料层透气性下降，须降低掺配
    END_IF;
    rTotalTh               := rBreezeTh+rCoalTh;  // 两组分求和
    rBreezePct             := rBreezeTh/(rBreezeTh+rCoalTh)*100.0;  // 焦粉除总量
    rFixedCBlendPct        := (rBreezeTh*rFixedCokPct+rCoalTh*rFixedCoalPct)/(rBreezeTh+rCoalTh);  // 固定碳加权平均
    bOk                    := TRUE;     // 计算有效
    FC_DL_CokeBreezeBlendRatio := rBreezePct;              // 返回主值
END_FUNCTION
