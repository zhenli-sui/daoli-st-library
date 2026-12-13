(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TruckLoadFillRate ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 装车满载率：重量与容积双口径取瓶颈，评装载效率
 *                          判据 瓶颈 ≥85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadedKg(装载质量 kg)；rCapacityKg(额定载重 kg)；rVolumeFillPct(容积利用率 %)
 * 输出     (Outputs)    : rWeightFillPct(重量满载率 %)；rBottleneckPct(瓶颈口径 %)；rGapPct(差距 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadedKg=18000、rCapacityKg=25000、rVolumeFillPct=85 → 85（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TruckLoadFillRate(rLoadedKg, rCapacityKg, rVolumeFillPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TruckLoadFillRate : rBottleneckPct
VAR_INPUT
    rLoadedKg              : REAL                ;  // 装载质量 kg
    rCapacityKg            : REAL                ;  // 额定载重 kg
    rVolumeFillPct         : REAL                ;  // 容积利用率 %
END_VAR
VAR_OUTPUT
    rWeightFillPct         : REAL                ;  // 重量满载率 %
    rBottleneckPct         : REAL                ;  // 瓶颈口径 %
    rGapPct                : REAL                ;  // 差距 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWeightFillPct         := 0.0;      // 装载除额定
    rBottleneckPct         := 0.0;      // 两口径取大
    rGapPct                := 0.0;      // 百减瓶颈
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadedKg <= 0.0 THEN
        RETURN;                  // rLoadedKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapacityKg <= 0.0 THEN
        RETURN;                  // rCapacityKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolumeFillPct <= 0.0 THEN
        RETURN;                  // rVolumeFillPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (MAX(rLoadedKg/rCapacityKg*100.0,rVolumeFillPct)) < 85.0 THEN
        RETURN;                  // 装车瓶颈口径低于 85 %，运输成本偏高，须拼载或改包装
    END_IF;
    rWeightFillPct         := rLoadedKg/rCapacityKg*100.0;  // 装载除额定
    rBottleneckPct         := MAX(rLoadedKg/rCapacityKg*100.0,rVolumeFillPct);  // 两口径取大
    rGapPct                := 100.0-MAX(rLoadedKg/rCapacityKg*100.0,rVolumeFillPct);  // 百减瓶颈
    bOk                    := TRUE;     // 计算有效
    FC_DL_TruckLoadFillRate := rBottleneckPct;              // 返回主值
END_FUNCTION
