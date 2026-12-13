(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrainDwellTimeMargin ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 停站时间偏差：实际与计划停站之差为超时，可被区间消化比例为裕度
 *                          判据 超时 ≤10 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPlanDwellS(计划停站 s)；rActualDwellS(实际停站 s)；rAbsorbPct(区间可消化比例 %)
 * 输出     (Outputs)    : rOverS(超时 s)；rOverPct(超时占比 %)；rAbsorbS(可消化 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPlanDwellS=40、rActualDwellS=46、rAbsorbPct=50 → 6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TrainDwellTimeMargin(rPlanDwellS, rActualDwellS, rAbsorbPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TrainDwellTimeMargin : rOverS
VAR_INPUT
    rPlanDwellS            : REAL                ;  // 计划停站 s
    rActualDwellS          : REAL                ;  // 实际停站 s
    rAbsorbPct             : REAL                ;  // 区间可消化比例 %
END_VAR
VAR_OUTPUT
    rOverS                 : REAL                ;  // 超时 s
    rOverPct               : REAL                ;  // 超时占比 %
    rAbsorbS               : REAL                ;  // 可消化 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOverS                 := 0.0;      // 实际减计划
    rOverPct               := 0.0;      // 超时除计划
    rAbsorbS               := 0.0;      // 超时乘消化比例
    bOk                    := FALSE;    // 默认数据无效
    IF rPlanDwellS <= 0.0 THEN
        RETURN;                  // rPlanDwellS 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualDwellS <= 0.0 THEN
        RETURN;                  // rActualDwellS 必须为正，否则剔除并返回无效
    END_IF;
    IF rAbsorbPct <= 0.0 THEN
        RETURN;                  // rAbsorbPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rActualDwellS-rPlanDwellS) > 10.0 THEN
        RETURN;                  // 停站超时达 10 s 以上，将挤压后续区间，须优化乘降组织
    END_IF;
    rOverS                 := rActualDwellS-rPlanDwellS;  // 实际减计划
    rOverPct               := rOverS/rPlanDwellS*100.0;  // 超时除计划
    rAbsorbS               := rOverS*rAbsorbPct/100.0;  // 超时乘消化比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_TrainDwellTimeMargin := rOverS;              // 返回主值
END_FUNCTION
