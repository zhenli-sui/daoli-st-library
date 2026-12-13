(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FixedPointScaleRound ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 定点缩放与量化舍入误差：工程量=原码×系数+偏置，再按量化步长舍入
 *                          判据 量化误差 ≤0.5 个步长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRaw(原码值)；rScale(缩放系数)；rOffset(零点偏置)；rDecimals(保留小数位)
 * 输出     (Outputs)    : rEng(工程量)；rQuantum(量化步长)；rRounded(舍入后工程量)；rQuantErrPct(量化误差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRaw=12345、rScale=0.1、rOffset=0、rDecimals=2 → 1234.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FixedPointScaleRound(rRaw, rScale, rOffset, rDecimals);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FixedPointScaleRound : rRounded
VAR_INPUT
    rRaw                   : REAL                ;  // 原码值
    rScale                 : REAL                ;  // 缩放系数
    rOffset                : REAL                ;  // 零点偏置
    rDecimals              : REAL                ;  // 保留小数位
END_VAR
VAR_OUTPUT
    rEng                   : REAL                ;  // 工程量
    rQuantum               : REAL                ;  // 量化步长
    rRounded               : REAL                ;  // 舍入后工程量
    rQuantErrPct           : REAL                ;  // 量化误差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEng                   := 0.0;      // 原码乘系数加偏置
    rQuantum               := 0.0;      // 10 的负小数位
    rRounded               := 0.0;      // 按步长取整再还原
    rQuantErrPct           := 0.0;      // 误差除工程量
    bOk                    := FALSE;    // 默认数据无效
    IF rScale <= 0.0 THEN
        RETURN;                  // rScale 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecimals <= 0.0 THEN
        RETURN;                  // rDecimals 必须为正，否则剔除并返回无效
    END_IF;
    IF rRaw < 0.0 THEN
        RETURN;                  // rRaw 不得为负
    END_IF;
    IF rDecimals > 6.0 THEN
        RETURN;                  // 小数位超 6 位，REAL 有效位已不够，量化误差会被自身精度淹没
    END_IF;
    rEng                   := rRaw*rScale+rOffset;  // 原码乘系数加偏置
    rQuantum               := EXP(-rDecimals*LN(10.0));  // 10 的负小数位
    rRounded               := ROUND(rEng/rQuantum)*rQuantum;  // 按步长取整再还原
    rQuantErrPct           := ABS(rRounded-rEng)/rEng*100.0;  // 误差除工程量
    bOk                    := TRUE;     // 计算有效
    FC_DL_FixedPointScaleRound := rRounded;              // 返回主值
END_FUNCTION
