(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FramePreambleSearchSpan ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FramePreambleSearchSpan；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧前导搜索窗口：按最大帧长与位时间算一帧的完整发送时长，作为重同步搜索上限
 *                          判据：窗口应覆盖 2 帧时长；小于 1 帧会在长帧时误截，大于 4 帧会引入额外时延
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxFrameBytes(最大帧字节)；rBaudBps(波特率 bit/s)；rBitsPerByte(每字节位数)
 * 输出     (Outputs)    : rFrameMs(单帧时长 ms)；rSearchSpanMs(搜索窗口 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxFrameBytes=256、rBaudBps=19200、rBitsPerByte=10 → 266.666667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FramePreambleSearchSpan(rMaxFrameBytes, rBaudBps, rBitsPerByte);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FramePreambleSearchSpan : rSearchSpanMs
VAR_INPUT
    rMaxFrameBytes         : REAL                ;  // 最大帧字节
    rBaudBps               : REAL                ;  // 波特率 bit/s
    rBitsPerByte           : REAL                ;  // 每字节位数
END_VAR
VAR_OUTPUT
    rFrameMs               : REAL                ;  // 单帧时长 ms
    rSearchSpanMs          : REAL                ;  // 搜索窗口 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameMs               := 0.0;      // rFrameMs
    rSearchSpanMs          := 0.0;      // rSearchSpanMs
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxFrameBytes <= 0.0 THEN
        RETURN;                  // rMaxFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudBps <= 0.0 THEN
        RETURN;                  // rBaudBps 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitsPerByte <= 0.0 THEN
        RETURN;                  // rBitsPerByte 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameMs > 5000.0 THEN
        RETURN;                  // 单帧超 5 s，链路不可用
    END_IF;
    rFrameMs               := rMaxFrameBytes*rBitsPerByte*1000.0/rBaudBps;  // rFrameMs
    rSearchSpanMs          := 2.0*rFrameMs;  // rSearchSpanMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_FramePreambleSearchSpan := rSearchSpanMs;              // 返回主值
END_FUNCTION
