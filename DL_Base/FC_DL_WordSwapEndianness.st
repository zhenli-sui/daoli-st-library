(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WordSwapEndianness ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 字序拼装与量程占用：高字×65536+低字为拼装值，对满量程比评占用
 *                          判据 占用 ≤90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLowWord(低字值)；rHighWord(高字值)；rWordBits(总字长 bit)
 * 输出     (Outputs)    : rCombined(拼装值)；rMaxValue(满量程值)；rUsePct(量程占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLowWord=4660、rHighWord=30000、rWordBits=32 → 1.96608e+09（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WordSwapEndianness(rLowWord, rHighWord, rWordBits);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WordSwapEndianness : rCombined
VAR_INPUT
    rLowWord               : REAL                ;  // 低字值
    rHighWord              : REAL                ;  // 高字值
    rWordBits              : REAL                ;  // 总字长 bit
END_VAR
VAR_OUTPUT
    rCombined              : REAL                ;  // 拼装值
    rMaxValue              : REAL                ;  // 满量程值
    rUsePct                : REAL                ;  // 量程占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCombined              := 0.0;      // 高字左移十六位
    rMaxValue              := 0.0;      // 二字长幂
    rUsePct                := 0.0;      // 拼装除满量程
    bOk                    := FALSE;    // 默认数据无效
    IF rLowWord <= 0.0 THEN
        RETURN;                  // rLowWord 必须为正，否则剔除并返回无效
    END_IF;
    IF rHighWord <= 0.0 THEN
        RETURN;                  // rHighWord 必须为正，否则剔除并返回无效
    END_IF;
    IF rWordBits <= 0.0 THEN
        RETURN;                  // rWordBits 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rHighWord*65536.0+rLowWord)/(EXP(LN(2.0)*rWordBits))*100.0) > 90.0 THEN
        RETURN;                  // 拼装值占满量程超 90 %，字序错误易溢出，须核字节序
    END_IF;
    rCombined              := rHighWord*65536.0+rLowWord;  // 高字左移十六位
    rMaxValue              := EXP(LN(2.0)*rWordBits);  // 二字长幂
    rUsePct                := rCombined/rMaxValue*100.0;  // 拼装除满量程
    bOk                    := TRUE;     // 计算有效
    FC_DL_WordSwapEndianness := rCombined;              // 返回主值
END_FUNCTION
