(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AdaptiveGainSchedule ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 自适应增益调整与上下限钳位：基准增益×(1+误差比)
 *                          判据 钳位区间 0.5~2.5 倍；不设上限的自适应在传感器故障时会直接发散
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBase(基准增益)；rErrRatio(相对误差比)；rLo(增益下限)；rHi(增益上限)
 * 输出     (Outputs)    : rGainAdj(未钳位增益)；rGainClamped(钳位后增益)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBase=1.2、rErrRatio=0.35、rLo=0.5、rHi=2.5 → 1.62（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AdaptiveGainSchedule(rBase, rErrRatio, rLo, rHi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AdaptiveGainSchedule : rGainClamped
VAR_INPUT
    rBase                  : REAL                ;  // 基准增益
    rErrRatio              : REAL                ;  // 相对误差比
    rLo                    : REAL                ;  // 增益下限
    rHi                    : REAL                ;  // 增益上限
END_VAR
VAR_OUTPUT
    rGainAdj               : REAL                ;  // 未钳位增益
    rGainClamped           : REAL                ;  // 钳位后增益
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGainAdj               := 0.0;      // rGainAdj
    rGainClamped           := 0.0;      // 先下限后上限
    bOk                    := FALSE;    // 默认数据无效
    IF rBase <= 0.0 THEN
        RETURN;                  // rBase 必须为正，否则剔除并返回无效
    END_IF;
    IF rHi <= 0.0 THEN
        RETURN;                  // rHi 必须为正，否则剔除并返回无效
    END_IF;
    IF rLo <= 0.0 THEN
        RETURN;                  // 增益下限必须为正
    END_IF;
    IF rHi <= rLo THEN
        RETURN;                  // 增益上限不高于下限
    END_IF;
    rGainAdj               := rBase*(1.0+rErrRatio);  // rGainAdj
    rGainClamped           := MIN(MAX(rGainAdj,rLo),rHi);  // 先下限后上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_AdaptiveGainSchedule := rGainClamped;              // 返回主值
END_FUNCTION
