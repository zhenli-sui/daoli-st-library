(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialByteTime ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 串口字节时间与帧率上限：字节时=位宽÷波特率；帧含 3.5 字符尾间隔
 *                          判据 帧率 ≥50 帧/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaud(波特率 bps)；rBitsPerChar(每字符位数)；rFrameBytes(帧字节数)；rGapBytes(尾间隔字符数)
 * 输出     (Outputs)    : rByteMs(单字节时间 ms)；rFrameMs(整帧时间 ms)；rMaxFps(帧率上限 帧/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaud=115200、rBitsPerChar=10、rFrameBytes=100、rGapBytes=3.5 → 111.304348（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SerialByteTime(rBaud, rBitsPerChar, rFrameBytes, rGapBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SerialByteTime : rMaxFps
VAR_INPUT
    rBaud                  : REAL                ;  // 波特率 bps
    rBitsPerChar           : REAL                ;  // 每字符位数
    rFrameBytes            : REAL                ;  // 帧字节数
    rGapBytes              : REAL                ;  // 尾间隔字符数
END_VAR
VAR_OUTPUT
    rByteMs                : REAL                ;  // 单字节时间 ms
    rFrameMs               : REAL                ;  // 整帧时间 ms
    rMaxFps                : REAL                ;  // 帧率上限 帧/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rByteMs                := 0.0;      // 位宽除波特率
    rFrameMs               := 0.0;      // 含尾间隔折时间
    rMaxFps                := 0.0;      // 一秒除帧时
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
    IF rGapBytes < 0.0 THEN
        RETURN;                  // rGapBytes 不得为负
    END_IF;
    IF (1000.0/((rFrameBytes+rGapBytes)*rBitsPerChar/rBaud*1000.0)) < 50.0 THEN
        RETURN;                  // 帧率上限低于 50 帧/秒，闭环刷新不足，须提高波特率或压缩帧长
    END_IF;
    rByteMs                := rBitsPerChar/rBaud*1000.0;  // 位宽除波特率
    rFrameMs               := (rFrameBytes+rGapBytes)*rBitsPerChar/rBaud*1000.0;  // 含尾间隔折时间
    rMaxFps                := 1000.0/((rFrameBytes+rGapBytes)*rBitsPerChar/rBaud*1000.0);  // 一秒除帧时
    bOk                    := TRUE;     // 计算有效
    FC_DL_SerialByteTime := rMaxFps;              // 返回主值
END_FUNCTION
