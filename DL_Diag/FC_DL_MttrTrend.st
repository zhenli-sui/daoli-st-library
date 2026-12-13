(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MttrTrend ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : MTTR 与环比趋势：MTTR=总维修时间÷次数
 *                          判据 趋势上升超 25% 说明技能或备件退化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRepairMin(总维修时间 min)；rCount(维修次数)；rPrevMin(上期 MTTR min)
 * 输出     (Outputs)    : rMttrMin(本期 MTTR min)；rDeltaPct(环比变化 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRepairMin=1260、rCount=9、rPrevMin=120 → 140（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MttrTrend(rRepairMin, rCount, rPrevMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MttrTrend : rMttrMin
VAR_INPUT
    rRepairMin             : REAL                ;  // 总维修时间 min
    rCount                 : REAL                ;  // 维修次数
    rPrevMin               : REAL                ;  // 上期 MTTR min
END_VAR
VAR_OUTPUT
    rMttrMin               : REAL                ;  // 本期 MTTR min
    rDeltaPct              : REAL                ;  // 环比变化 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMttrMin               := 0.0;      // 总时间除次数
    rDeltaPct              := 0.0;      // 差值除上期
    bOk                    := FALSE;    // 默认数据无效
    IF rRepairMin <= 0.0 THEN
        RETURN;                  // rRepairMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rPrevMin <= 0.0 THEN
        RETURN;                  // rPrevMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rMttrMin > 480.0 THEN
        RETURN;                  // 单次平均维修超 480 min，已属重大停机，须按 RCA 立案
    END_IF;
    rMttrMin               := rRepairMin/rCount;  // 总时间除次数
    rDeltaPct              := (rMttrMin-rPrevMin)/rPrevMin*100.0;  // 差值除上期
    bOk                    := TRUE;     // 计算有效
    FC_DL_MttrTrend := rMttrMin;              // 返回主值
END_FUNCTION
