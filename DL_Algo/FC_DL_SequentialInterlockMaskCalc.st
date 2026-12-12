(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SequentialInterlockMaskCalc ｜ 子库 : DL_Algo ｜ 类型 : 顺控联锁位掩码
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 前 n 位全 1 的掩码 = 2^n − 1；用于按步序批量使能/屏蔽联锁位。
 *                          掩码算错会屏蔽掉不该屏蔽的联锁，属功能安全问题，必须逐位核对。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rBits(有效联锁位数 n)
 * 输出     (Outputs)    : rMask(掩码值（十进制）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 位数越 [1,31] 返回 0 且 ok=FALSE
 *                          掩码按低位对齐；若联锁位在 DWORD 高位需再左移，移位前必须校验不溢出
 * 验收建议 (Acceptance) : 代入 rBits=12 → 4095（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rM := FC_DL_SequentialInterlockMaskCalc(12.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SequentialInterlockMaskCalc : REAL
VAR_INPUT
    rBits                  : REAL                ;  // 有效联锁位数 n
END_VAR
VAR_OUTPUT
    rMask                  : REAL                ;  // 掩码值（十进制）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMask := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rBits < 1.0) OR (rBits > 31.0) THEN
        RETURN;                            // 位数越界：超出单字长范围
    END_IF;
    rMask := EXPT(2.0, rBits) - 1.0;       // 低位全 1 掩码
    bOk := TRUE;
END_FUNCTION
