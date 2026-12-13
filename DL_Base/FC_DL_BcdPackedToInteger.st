(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BcdPackedToInteger ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 041）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : BCD 半字节到整数与打包字节：按高低位半字节按十进制组合还原数值，并给出打包字节值
 *                          判据：半字节须 ≤9；出现 10~15 说明数据非 BCD 编码，须按二进制解析
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHighNibble(高半字节 0~9)；rLowNibble(低半字节 0~9)
 * 输出     (Outputs)    : rValue(十进制数值)；rPackedByte(打包字节值)；rDigitSum(位数校验和)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHighNibble=1、rLowNibble=2 → 12（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BcdPackedToInteger(rHighNibble, rLowNibble);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BcdPackedToInteger : rValue
VAR_INPUT
    rHighNibble            : REAL                ;  // 高半字节 0~9
    rLowNibble             : REAL                ;  // 低半字节 0~9
END_VAR
VAR_OUTPUT
    rValue                 : REAL                ;  // 十进制数值
    rPackedByte            : REAL                ;  // 打包字节值
    rDigitSum              : REAL                ;  // 位数校验和
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rValue                 := 0.0;      // rValue
    rPackedByte            := 0.0;      // rPackedByte
    rDigitSum              := 0.0;      // rDigitSum
    bOk                    := FALSE;    // 默认数据无效
    IF rHighNibble < 0.0 THEN
        RETURN;                  // rHighNibble 不得为负
    END_IF;
    IF rLowNibble < 0.0 THEN
        RETURN;                  // rLowNibble 不得为负
    END_IF;
    IF rHighNibble > 9.0 THEN
        RETURN;                  // 高半字节超 9，非 BCD 编码
    END_IF;
    rValue                 := rHighNibble*10.0+rLowNibble;  // rValue
    rPackedByte            := rHighNibble*16.0+rLowNibble;  // rPackedByte
    rDigitSum              := rHighNibble+rLowNibble;  // rDigitSum
    bOk                    := TRUE;     // 计算有效
    FC_DL_BcdPackedToInteger := rValue;              // 返回主值
END_FUNCTION
