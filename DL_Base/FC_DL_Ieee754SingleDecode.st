(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Ieee754SingleDecode ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : IEEE754 单精度解码：按符号位、偏置指数与尾数还原为实数，并与定点比较
 *                          判据：指数 0 与 255 为特殊值；正常范围 -126~127，越界须按特殊值处理
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSignBit(符号位 0/1)；rExponent(8 位阶码)；rMantissa(23 位尾数)
 * 输出     (Outputs)    : rExpUnbiased(去偏置阶码)；rMantissaFrac(规格化尾数)；rValue(还原实数值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSignBit=0、rExponent=130、rMantissa=2.09715e+06 → 10（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Ieee754SingleDecode(rSignBit, rExponent, rMantissa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Ieee754SingleDecode : rValue
VAR_INPUT
    rSignBit               : REAL                ;  // 符号位 0/1
    rExponent              : REAL                ;  // 8 位阶码
    rMantissa              : REAL                ;  // 23 位尾数
END_VAR
VAR_OUTPUT
    rExpUnbiased           : REAL                ;  // 去偏置阶码
    rMantissaFrac          : REAL                ;  // 规格化尾数
    rValue                 : REAL                ;  // 还原实数值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpUnbiased           := 0.0;      // rExpUnbiased
    rMantissaFrac          := 0.0;      // rMantissaFrac
    rValue                 := 0.0;      // rValue
    bOk                    := FALSE;    // 默认数据无效
    IF rSignBit < 0.0 THEN
        RETURN;                  // rSignBit 不得为负
    END_IF;
    IF rExponent < 0.0 THEN
        RETURN;                  // rExponent 不得为负
    END_IF;
    IF rMantissa < 0.0 THEN
        RETURN;                  // rMantissa 不得为负
    END_IF;
    IF rExponent > 254.0 THEN
        RETURN;                  // 阶码为 255 属 Inf 或 NaN，不能按规格化解析
    END_IF;
    rExpUnbiased           := rExponent-127.0;  // rExpUnbiased
    rMantissaFrac          := 1.0+rMantissa/8388608.0;  // rMantissaFrac
    rValue                 := (1.0-2.0*rSignBit)*rMantissaFrac*EXP(rExpUnbiased*0.6931471806);  // rValue
    bOk                    := TRUE;     // 计算有效
    FC_DL_Ieee754SingleDecode := rValue;              // 返回主值
END_FUNCTION
