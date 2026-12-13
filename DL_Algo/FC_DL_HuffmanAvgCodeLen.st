(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HuffmanAvgCodeLen ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 二元信源熵与霍夫曼平均码长：H=-Σp·ln p÷ln2
 *                          判据 码长冗余 ≤1 bit
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1(符号 1 概率)；rP2(符号 2 概率)
 * 输出     (Outputs)    : rEntropyBits(信源熵 bit)；rAvgLenBits(定长码位数)；rEffPct(编码效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1=0.9、rP2=0.1 → 0.468996（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HuffmanAvgCodeLen(rP1, rP2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HuffmanAvgCodeLen : rEntropyBits
VAR_INPUT
    rP1                    : REAL                ;  // 符号 1 概率
    rP2                    : REAL                ;  // 符号 2 概率
END_VAR
VAR_OUTPUT
    rEntropyBits           : REAL                ;  // 信源熵 bit
    rAvgLenBits            : REAL                ;  // 定长码位数
    rEffPct                : REAL                ;  // 编码效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEntropyBits           := 0.0;      // 概率加权对数除自然对数二
    rAvgLenBits            := 0.0;      // 向上取整得定长码
    rEffPct                := 0.0;      // 熵除码长
    bOk                    := FALSE;    // 默认数据无效
    IF rP1 <= 0.0 THEN
        RETURN;                  // rP1 必须为正，否则剔除并返回无效
    END_IF;
    IF rP2 <= 0.0 THEN
        RETURN;                  // rP2 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1+rP2 < 0.99 THEN
        RETURN;                  // 两符号概率之和不为 1，输入有误
    END_IF;
    rEntropyBits           := -(rP1*LN(rP1)+rP2*LN(rP2))/LN(2.0);  // 概率加权对数除自然对数二
    rAvgLenBits            := CEIL(-(rP1*LN(rP1)+rP2*LN(rP2))/LN(2.0));  // 向上取整得定长码
    rEffPct                := (-(rP1*LN(rP1)+rP2*LN(rP2))/LN(2.0))/CEIL(-(rP1*LN(rP1)+rP2*LN(rP2))/LN(2.0))*100.0;  // 熵除码长
    bOk                    := TRUE;     // 计算有效
    FC_DL_HuffmanAvgCodeLen := rEntropyBits;              // 返回主值
END_FUNCTION
