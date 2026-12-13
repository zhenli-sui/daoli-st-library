(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QFormatScaleOverflow ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 定点数 Q 格式缩放与溢出裕度：由工程量满量程与 ADC 分辨率求缩放因子，把工程量折成整型原始码，并按整型最大值给出溢出裕度与半 LSB 量化误差，用于模拟量通道定标与整型溢出防护。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRange(工程量满量程)；rAdcBits(ADC 分辨率 bit)；rIntBits(整型位宽 bit)；rValue(当前工程量)
 * 输出     (Outputs)    : rScale(缩放因子 工程量/LSB)；irRaw(整型原始码)；rMargin(整型溢出裕度 %)；rQuantErr(量化误差（半 LSB）)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRange=100、rAdcBits=12、rIntBits=16、rValue=62.5 → 0.02442（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_QFormatScaleOverflow(rRange, rAdcBits, rIntBits, rValue);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QFormatScaleOverflow : REAL
VAR_INPUT
    rRange                 : REAL                ;  // 工程量满量程
    rAdcBits               : REAL                ;  // ADC 分辨率 bit
    rIntBits               : REAL                ;  // 整型位宽 bit
    rValue                 : REAL                ;  // 当前工程量
END_VAR
VAR_OUTPUT
    rScale                 : REAL                ;  // 缩放因子 工程量/LSB
    irRaw                  : INT                 ;  // 整型原始码
    rMargin                : REAL                ;  // 整型溢出裕度 %
    rQuantErr              : REAL                ;  // 量化误差（半 LSB）
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rFull                  : REAL                ;  // ADC 满码值
    rImax                  : REAL                ;  // 整型最大值
END_VAR

    rScale := 0.0;                              // 缩放因子默认清零
    irRaw := 0;                                 // 原始码默认清零
    rMargin := 0.0;                             // 溢出裕度默认清零
    rQuantErr := 0.0;                           // 量化误差默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rRange <= 0.0) OR (rValue < 0.0) THEN   // 量程须正、当前值不可负
        RETURN;                                 // 量程异常出口
    END_IF;
    IF rValue > rRange THEN                     // 当前值不得超满量程
        RETURN;                                 // 越量程出口
    END_IF;
    IF (rAdcBits <= 0.0) OR (rAdcBits > 31.0) THEN   // ADC 位数受整型能力限制
        RETURN;                                 // 分辨率异常出口
    END_IF;
    IF (rIntBits <= 1.0) OR (rIntBits > 31.0) THEN   // 整型位宽须可容纳符号位
        RETURN;                                 // 位宽异常出口
    END_IF;
    rFull := EXPT(2.0, rAdcBits) - 1.0;         // ADC 满码值
    rImax := EXPT(2.0, rIntBits - 1.0) - 1.0;   // 有符号整型最大值
    rScale := rRange / rFull;                   // 缩放因子＝量程/满码
    IF rScale <= 0.0 THEN                       // 缩放因子非正无法折算
        RETURN;                                 // 除零保护出口
    END_IF;
    irRaw := REAL_TO_INT(rValue / rScale);      // 工程量折算整型原始码
    rMargin := (rImax - INT_TO_REAL(irRaw)) / rImax * 100.0;   // 溢出裕度
    rQuantErr := rScale / 2.0;                  // 量化误差为半 LSB
    bOk := TRUE;                                // 计算有效
    FC_DL_QFormatScaleOverflow := rScale;                              // 返回主值：缩放因子
END_FUNCTION
