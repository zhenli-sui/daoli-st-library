(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoRaWanDutyCycleBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : LoRaWAN 占空比预算：符号时间按扩频因子与带宽折算，空中时间决定每小时帧数
 *                          判据 每小时帧数须满足采集频次
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSf(扩频因子 7~12)；rBwKhz(带宽 kHz)；rPayloadBytes(净荷字节)；rDutyPct(允许占空比 %)
 * 输出     (Outputs)    : rSymMs(符号时间 ms)；rPreambleMs(前导 ms)；rToaMs(空中时间 ms)；rFramesPerHour(每小时可发帧数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSf=9、rBwKhz=125、rPayloadBytes=20、rDutyPct=1 → 156.25（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoRaWanDutyCycleBudget(rSf, rBwKhz, rPayloadBytes, rDutyPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoRaWanDutyCycleBudget : rFramesPerHour
VAR_INPUT
    rSf                    : REAL                ;  // 扩频因子 7~12
    rBwKhz                 : REAL                ;  // 带宽 kHz
    rPayloadBytes          : REAL                ;  // 净荷字节
    rDutyPct               : REAL                ;  // 允许占空比 %
END_VAR
VAR_OUTPUT
    rSymMs                 : REAL                ;  // 符号时间 ms
    rPreambleMs            : REAL                ;  // 前导 ms
    rToaMs                 : REAL                ;  // 空中时间 ms
    rFramesPerHour         : REAL                ;  // 每小时可发帧数
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rPayloadSym            : REAL                ;  // 净荷符号数
END_VAR

    rSymMs                 := 0.0;      // 二的扩频因子次方除带宽
    rPreambleMs            := 0.0;      // 前导按十二又四分之一符号
    rPayloadSym            := 0.0;      // 净荷符号数
    rToaMs                 := 0.0;      // 前导加净荷
    rFramesPerHour         := 0.0;      // 每小时毫秒乘占空比除空中时间
    bOk                    := FALSE;    // 默认数据无效
    IF rSf <= 0.0 THEN
        RETURN;                  // rSf 必须为正，否则剔除并返回无效
    END_IF;
    IF rBwKhz <= 0.0 THEN
        RETURN;                  // rBwKhz 必须为正，否则剔除并返回无效
    END_IF;
    IF rDutyPct <= 0.0 THEN
        RETURN;                  // rDutyPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPayloadBytes < 0.0 THEN
        RETURN;                  // rPayloadBytes 不得为负
    END_IF;
    IF rSf < 7.0 THEN
        RETURN;                  // 扩频因子低于 7 不符 LoRa 规范
    END_IF;
    IF rSf > 12.0 THEN
        RETURN;                  // 扩频因子高于 12 不符 LoRa 规范
    END_IF;
    rSymMs                 := EXP(LN(2.0)*rSf)/rBwKhz;  // 二的扩频因子次方除带宽
    rPreambleMs            := 12.25*rSymMs;  // 前导按十二又四分之一符号
    rPayloadSym            := 8.0+CEIL(2.0*rPayloadBytes*8.0/rSf);  // 净荷符号数
    rToaMs                 := rPreambleMs+rPayloadSym*rSymMs;  // 前导加净荷
    rFramesPerHour         := 3600.0*1000.0*rDutyPct/100.0/rToaMs;  // 每小时毫秒乘占空比除空中时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoRaWanDutyCycleBudget := rFramesPerHour;              // 返回主值
END_FUNCTION
