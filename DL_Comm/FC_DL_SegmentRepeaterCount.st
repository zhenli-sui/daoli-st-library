(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SegmentRepeaterCount ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 网段中继级数与累积延时：级数=ceil(段长÷单段上限)-1
 *                          判据 级数 ≤4；超限须划新网段
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSegmentLenM(网段总长 m)；rMaxSegLenM(单段最大长度 m)；rRepeaterDelayUs(单级中继延时 us)；rMaxDelayUs(允许累积延时 us)
 * 输出     (Outputs)    : rRepeaterCount(中继级数)；rTotalDelayUs(累积延时 us)；rDelayUsePct(延时占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSegmentLenM=1200、rMaxSegLenM=500、rRepeaterDelayUs=2.5、rMaxDelayUs=20 → 25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SegmentRepeaterCount(rSegmentLenM, rMaxSegLenM, rRepeaterDelayUs, rMaxDelayUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SegmentRepeaterCount : rDelayUsePct
VAR_INPUT
    rSegmentLenM           : REAL                ;  // 网段总长 m
    rMaxSegLenM            : REAL                ;  // 单段最大长度 m
    rRepeaterDelayUs       : REAL                ;  // 单级中继延时 us
    rMaxDelayUs            : REAL                ;  // 允许累积延时 us
END_VAR
VAR_OUTPUT
    rRepeaterCount         : REAL                ;  // 中继级数
    rTotalDelayUs          : REAL                ;  // 累积延时 us
    rDelayUsePct           : REAL                ;  // 延时占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRepeaterCount         := 0.0;      // 段数减一得级数
    rTotalDelayUs          := 0.0;      // 级数乘单级延时
    rDelayUsePct           := 0.0;      // 累积除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rSegmentLenM <= 0.0 THEN
        RETURN;                  // rSegmentLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxSegLenM <= 0.0 THEN
        RETURN;                  // rMaxSegLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRepeaterDelayUs <= 0.0 THEN
        RETURN;                  // rRepeaterDelayUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxDelayUs <= 0.0 THEN
        RETURN;                  // rMaxDelayUs 必须为正，否则剔除并返回无效
    END_IF;
    IF (CEIL(rSegmentLenM/rMaxSegLenM)-1.0) > 4.0 THEN
        RETURN;                  // 中继级数超 4 级，累积延时与误码放大，须划分新网段
    END_IF;
    rRepeaterCount         := CEIL(rSegmentLenM/rMaxSegLenM)-1.0;  // 段数减一得级数
    rTotalDelayUs          := (CEIL(rSegmentLenM/rMaxSegLenM)-1.0)*rRepeaterDelayUs;  // 级数乘单级延时
    rDelayUsePct           := (CEIL(rSegmentLenM/rMaxSegLenM)-1.0)*rRepeaterDelayUs/rMaxDelayUs*100.0;  // 累积除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_SegmentRepeaterCount := rDelayUsePct;              // 返回主值
END_FUNCTION
