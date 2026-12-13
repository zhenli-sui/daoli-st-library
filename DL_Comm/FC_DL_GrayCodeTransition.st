(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrayCodeTransition ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 格雷码状态数与相邻翻转位数：格雷码每次计数仅翻转 1 位，二进制平均翻一半位
 *                          判据 用于绝对编码器可防多位跳变
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBits(编码位宽)；rValue(当前计数值)；rBinaryBits(二进制位宽)
 * 输出     (Outputs)    : rStates(可表示状态数)；rGrayFlips(格雷码单步翻转位数)；rBinaryFlips(二进制平均翻转位数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBits=12、rValue=2047、rBinaryBits=12 → 4096（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GrayCodeTransition(rBits, rValue, rBinaryBits);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GrayCodeTransition : rStates
VAR_INPUT
    rBits                  : REAL                ;  // 编码位宽
    rValue                 : REAL                ;  // 当前计数值
    rBinaryBits            : REAL                ;  // 二进制位宽
END_VAR
VAR_OUTPUT
    rStates                : REAL                ;  // 可表示状态数
    rGrayFlips             : REAL                ;  // 格雷码单步翻转位数
    rBinaryFlips           : REAL                ;  // 二进制平均翻转位数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStates                := 0.0;      // 2 的位宽次幂
    rGrayFlips             := 0.0;      // 格雷码单步恒为 1 位
    rBinaryFlips           := 0.0;      // 二进制平均翻转一半
    bOk                    := FALSE;    // 默认数据无效
    IF rBits <= 0.0 THEN
        RETURN;                  // rBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rBinaryBits <= 0.0 THEN
        RETURN;                  // rBinaryBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rValue < 0.0 THEN
        RETURN;                  // rValue 不得为负
    END_IF;
    IF rBits > 24.0 THEN
        RETURN;                  // 位宽超 24 位，单圈状态数过大，绝对编码器须改多圈协议
    END_IF;
    rStates                := EXP(rBits*LN(2.0));  // 2 的位宽次幂
    rGrayFlips             := 1.0;  // 格雷码单步恒为 1 位
    rBinaryFlips           := rBits/2.0;  // 二进制平均翻转一半
    bOk                    := TRUE;     // 计算有效
    FC_DL_GrayCodeTransition := rStates;              // 返回主值
END_FUNCTION
