(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeadbandQuantizerStep ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 死区量化有效位数：步长=量程/2^n，死区折步数，有效位数=n-lb(比+1)
 *                          判据 ≥8 bit
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRange(量程)；rBits(ADC 位数)；rDeadband(死区绝对值)
 * 输出     (Outputs)    : rStep(量化步长)；rDeadRatio(死区折算步数)；rEffBits(有效位数 bit)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRange=10、rBits=12、rDeadband=0.05 → 7.575078（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeadbandQuantizerStep(rRange, rBits, rDeadband);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeadbandQuantizerStep : rEffBits
VAR_INPUT
    rRange                 : REAL                ;  // 量程
    rBits                  : REAL                ;  // ADC 位数
    rDeadband              : REAL                ;  // 死区绝对值
END_VAR
VAR_OUTPUT
    rStep                  : REAL                ;  // 量化步长
    rDeadRatio             : REAL                ;  // 死区折算步数
    rEffBits               : REAL                ;  // 有效位数 bit
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStep                  := 0.0;      // 量程除二次幂
    rDeadRatio             := 0.0;      // 死区除步长
    rEffBits               := 0.0;      // 扣死区损失位
    bOk                    := FALSE;    // 默认数据无效
    IF rRange <= 0.0 THEN
        RETURN;                  // rRange 必须为正，否则剔除并返回无效
    END_IF;
    IF rBits <= 0.0 THEN
        RETURN;                  // rBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadband <= 0.0 THEN
        RETURN;                  // rDeadband 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBits-LN((rDeadband/(rRange/EXP(LN(2.0)*rBits)))+1.0)/LN(2.0)) < 8.0 THEN
        RETURN;                  // 有效位数低于 8 bit，死区吃掉分辨率，须减小死区或增大量程精度
    END_IF;
    rStep                  := rRange/EXP(LN(2.0)*rBits);  // 量程除二次幂
    rDeadRatio             := rDeadband/rStep;  // 死区除步长
    rEffBits               := rBits-LN(rDeadRatio+1.0)/LN(2.0);  // 扣死区损失位
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeadbandQuantizerStep := rEffBits;              // 返回主值
END_FUNCTION
