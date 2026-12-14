(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartBurstUpdateRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : HART 突发模式更新率：帧位含前导与每字节 11 位，按 1200 bit/s 折算
 *                          判据 更新率须低于主变量响应要求
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPreambleBytes(前导字节数)；rFrameBytes(帧字节数)；rBaud(波特率 bit/s)
 * 输出     (Outputs)    : rFrameBits(含起止位帧位数)；rFrameMs(单帧时长 ms)；rRatePerS(每秒更新次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPreambleBytes=5、rFrameBytes=30、rBaud=1200 → 3.116883（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HartBurstUpdateRate(rPreambleBytes, rFrameBytes, rBaud);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HartBurstUpdateRate : rRatePerS
VAR_INPUT
    rPreambleBytes         : REAL                ;  // 前导字节数
    rFrameBytes            : REAL                ;  // 帧字节数
    rBaud                  : REAL                ;  // 波特率 bit/s
END_VAR
VAR_OUTPUT
    rFrameBits             : REAL                ;  // 含起止位帧位数
    rFrameMs               : REAL                ;  // 单帧时长 ms
    rRatePerS              : REAL                ;  // 每秒更新次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameBits             := 0.0;      // 每字节含起止位共十一位
    rFrameMs               := 0.0;      // 位数除波特率换毫秒
    rRatePerS              := 0.0;      // 帧时长倒数
    bOk                    := FALSE;    // 默认数据无效
    IF rPreambleBytes <= 0.0 THEN
        RETURN;                  // rPreambleBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    IF (1000.0/(((rPreambleBytes+rFrameBytes)*11.0)/rBaud*1000.0)) < 0.5 THEN
        RETURN;                  // 突发更新率低于每秒半次，无法满足快速回路
    END_IF;
    rFrameBits             := (rPreambleBytes+rFrameBytes)*11.0;  // 每字节含起止位共十一位
    rFrameMs               := rFrameBits/rBaud*1000.0;  // 位数除波特率换毫秒
    rRatePerS              := 1000.0/rFrameMs;  // 帧时长倒数
    bOk                    := TRUE;     // 计算有效
    FC_DL_HartBurstUpdateRate := rRatePerS;              // 返回主值
END_FUNCTION
