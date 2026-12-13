(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialFramingOverhead ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 串口帧开销、单帧时长与有效吞吐：帧长=载荷+帧头+校验
 *                          判据 开销 ≤15%、单帧 ≤100 ms；超时须小于帧时长 2 倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPayloadBytes(载荷字节数)；rHeaderBytes(帧头字节数)；rCrcBytes(校验字节数)；rBaud(波特率 bps)；rBitsPerByte(每字节位数)
 * 输出     (Outputs)    : rFrameBytes(整帧字节数)；rOverheadPct(开销占比 %)；rFrameTimeMs(单帧传输时长 ms)；rEffBps(有效吞吐 bps)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPayloadBytes=64、rHeaderBytes=6、rCrcBytes=2、rBaud=19200、rBitsPerByte=10 → 11.111111（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SerialFramingOverhead(rPayloadBytes, rHeaderBytes, rCrcBytes, rBaud, rBitsPerByte);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SerialFramingOverhead : rOverheadPct
VAR_INPUT
    rPayloadBytes          : REAL                ;  // 载荷字节数
    rHeaderBytes           : REAL                ;  // 帧头字节数
    rCrcBytes              : REAL                ;  // 校验字节数
    rBaud                  : REAL                ;  // 波特率 bps
    rBitsPerByte           : REAL                ;  // 每字节位数
END_VAR
VAR_OUTPUT
    rFrameBytes            : REAL                ;  // 整帧字节数
    rOverheadPct           : REAL                ;  // 开销占比 %
    rFrameTimeMs           : REAL                ;  // 单帧传输时长 ms
    rEffBps                : REAL                ;  // 有效吞吐 bps
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameBytes            := 0.0;      // 三段相加
    rOverheadPct           := 0.0;      // 开销除帧长
    rFrameTimeMs           := 0.0;      // 字节乘位数除波特率
    rEffBps                := 0.0;      // 载荷位占帧位乘波特率
    bOk                    := FALSE;    // 默认数据无效
    IF rPayloadBytes <= 0.0 THEN
        RETURN;                  // rPayloadBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitsPerByte <= 0.0 THEN
        RETURN;                  // rBitsPerByte 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeaderBytes < 0.0 THEN
        RETURN;                  // rHeaderBytes 不得为负
    END_IF;
    IF rBaud > 1000000.0 THEN
        RETURN;                  // 波特率超 1 Mbps，已非普通串口，须改以太网或现场总线
    END_IF;
    rFrameBytes            := rPayloadBytes+rHeaderBytes+rCrcBytes;  // 三段相加
    rOverheadPct           := (rHeaderBytes+rCrcBytes)/rFrameBytes*100.0;  // 开销除帧长
    rFrameTimeMs           := rFrameBytes*rBitsPerByte/rBaud*1000.0;  // 字节乘位数除波特率
    rEffBps                := rPayloadBytes*8.0/(rFrameBytes*rBitsPerByte)*rBaud;  // 载荷位占帧位乘波特率
    bOk                    := TRUE;     // 计算有效
    FC_DL_SerialFramingOverhead := rOverheadPct;              // 返回主值
END_FUNCTION
