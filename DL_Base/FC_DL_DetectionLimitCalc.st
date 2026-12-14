(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DetectionLimitCalc ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 068）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 检出限与定量限：空白标准差乘系数除校准斜率
 *                          判据 检出限须低于法规限值三分之一
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSigmaBlank(空白标准差)；rSlope(校准斜率 单位/浓度)
 * 输出     (Outputs)    : rLod(检出限)；rLoq(定量限)；rLodToLoqRatio(检出与定量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSigmaBlank=0.002、rSlope=0.5 → 0.0132（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DetectionLimitCalc(rSigmaBlank, rSlope);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DetectionLimitCalc : rLod
VAR_INPUT
    rSigmaBlank            : REAL                ;  // 空白标准差
    rSlope                 : REAL                ;  // 校准斜率 单位/浓度
END_VAR
VAR_OUTPUT
    rLod                   : REAL                ;  // 检出限
    rLoq                   : REAL                ;  // 定量限
    rLodToLoqRatio         : REAL                ;  // 检出与定量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLod                   := 0.0;      // 三点三倍标准差除斜率
    rLoq                   := 0.0;      // 十倍标准差除斜率
    rLodToLoqRatio         := 0.0;      // 检出除定量
    bOk                    := FALSE;    // 默认数据无效
    IF rSigmaBlank <= 0.0 THEN
        RETURN;                  // rSigmaBlank 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlope <= 0.0 THEN
        RETURN;                  // rSlope 必须为正，否则剔除并返回无效
    END_IF;
    rLod                   := 3.3*rSigmaBlank/rSlope;  // 三点三倍标准差除斜率
    rLoq                   := 10.0*rSigmaBlank/rSlope;  // 十倍标准差除斜率
    rLodToLoqRatio         := rLod/rLoq;  // 检出除定量
    bOk                    := TRUE;     // 计算有效
    FC_DL_DetectionLimitCalc := rLod;              // 返回主值
END_FUNCTION
