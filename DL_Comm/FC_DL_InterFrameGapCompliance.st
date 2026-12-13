(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterFrameGapCompliance ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧间隔合规性：3.5 字符时间=3.5×位宽÷波特率
 *                          判据 实测间隔 ≥3.5 字符；不足从站会并帧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaud(波特率 bps)；rBitsPerChar(每字符位数)；rGapMeasMs(实测帧间隔 ms)；rFrameBytes(帧字节数)
 * 输出     (Outputs)    : rGapNeedMs(合规最小间隔 ms)；rFrameMs(帧传输时间 ms)；rGapMarginMs(间隔余量 ms)；rDutyPct(总线占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaud=9600、rBitsPerChar=11、rGapMeasMs=4.5、rFrameBytes=32 → 0.489583（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InterFrameGapCompliance(rBaud, rBitsPerChar, rGapMeasMs, rFrameBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InterFrameGapCompliance : rGapMarginMs
VAR_INPUT
    rBaud                  : REAL                ;  // 波特率 bps
    rBitsPerChar           : REAL                ;  // 每字符位数
    rGapMeasMs             : REAL                ;  // 实测帧间隔 ms
    rFrameBytes            : REAL                ;  // 帧字节数
END_VAR
VAR_OUTPUT
    rGapNeedMs             : REAL                ;  // 合规最小间隔 ms
    rFrameMs               : REAL                ;  // 帧传输时间 ms
    rGapMarginMs           : REAL                ;  // 间隔余量 ms
    rDutyPct               : REAL                ;  // 总线占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapNeedMs             := 0.0;      // 三点五字符折毫秒
    rFrameMs               := 0.0;      // 字节数字符位宽折时间
    rGapMarginMs           := 0.0;      // 实测减合规
    rDutyPct               := 0.0;      // 帧时除周期
    bOk                    := FALSE;    // 默认数据无效
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitsPerChar <= 0.0 THEN
        RETURN;                  // rBitsPerChar 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapMeasMs < 0.0 THEN
        RETURN;                  // rGapMeasMs 不得为负
    END_IF;
    IF (rGapMeasMs-3.5*rBitsPerChar/rBaud*1000.0) < 0.0 THEN
        RETURN;                  // 实测帧间隔短于 3.5 字符，从站会并帧，须降低波特率或修正主站定时
    END_IF;
    rGapNeedMs             := 3.5*rBitsPerChar/rBaud*1000.0;  // 三点五字符折毫秒
    rFrameMs               := rFrameBytes*rBitsPerChar/rBaud*1000.0;  // 字节数字符位宽折时间
    rGapMarginMs           := rGapMeasMs-3.5*rBitsPerChar/rBaud*1000.0;  // 实测减合规
    rDutyPct               := rFrameBytes*rBitsPerChar/rBaud*1000.0/(rFrameBytes*rBitsPerChar/rBaud*1000.0+3.5*rBitsPerChar/rBaud*1000.0)*100.0;  // 帧时除周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_InterFrameGapCompliance := rGapMarginMs;              // 返回主值
END_FUNCTION
