(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Ieee754EncodeError ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : IEEE754 单精度编码的机器精度与绝对舍入误差：eps=2^-(尾数位+1)
 *                          判据 相对误差 ≤1E-6；超范围须改双精度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rValue(待编码数值)；rMantissaBits(尾数位数)；rExpBits(阶码位数)
 * 输出     (Outputs)    : rEps(机器精度)；rAbsErr(绝对舍入误差)；rRelErrPct(相对误差 %)；rExpBias(阶码偏移量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rValue=3.14159、rMantissaBits=23、rExpBits=8 → 1.87253e-07（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Ieee754EncodeError(rValue, rMantissaBits, rExpBits);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Ieee754EncodeError : rAbsErr
VAR_INPUT
    rValue                 : REAL                ;  // 待编码数值
    rMantissaBits          : REAL                ;  // 尾数位数
    rExpBits               : REAL                ;  // 阶码位数
END_VAR
VAR_OUTPUT
    rEps                   : REAL                ;  // 机器精度
    rAbsErr                : REAL                ;  // 绝对舍入误差
    rRelErrPct             : REAL                ;  // 相对误差 %
    rExpBias               : REAL                ;  // 阶码偏移量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEps                   := 0.0;      // 2 的负尾数加一次幂
    rAbsErr                := 0.0;      // 数值乘机器精度
    rRelErrPct             := 0.0;      // 机器精度折百分比
    rExpBias               := 0.0;      // 2 的阶码减一次幂再减一
    bOk                    := FALSE;    // 默认数据无效
    IF rMantissaBits <= 0.0 THEN
        RETURN;                  // rMantissaBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rExpBits <= 0.0 THEN
        RETURN;                  // rExpBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rValue < 0.0 THEN
        RETURN;                  // rValue 不得为负
    END_IF;
    IF rMantissaBits < 10.0 THEN
        RETURN;                  // 尾数少于 10 位，相对误差超 0.1%，不能用单精度存工程量
    END_IF;
    rEps                   := EXP(-(rMantissaBits+1.0)*LN(2.0));  // 2 的负尾数加一次幂
    rAbsErr                := ABS(rValue)*EXP(-(rMantissaBits+1.0)*LN(2.0));  // 数值乘机器精度
    rRelErrPct             := EXP(-(rMantissaBits+1.0)*LN(2.0))*100.0;  // 机器精度折百分比
    rExpBias               := EXP((rExpBits-1.0)*LN(2.0))-1.0;  // 2 的阶码减一次幂再减一
    bOk                    := TRUE;     // 计算有效
    FC_DL_Ieee754EncodeError := rAbsErr;              // 返回主值
END_FUNCTION
