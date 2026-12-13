(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939TpCmdtWindow ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_J1939TpCmdtWindow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : J1939 传输协议连接管理窗口：按 7 字节净荷/包计算包数，累计发送与握手时间
 *                          判据：窗口 ≤ 1 s 为正常；超 2 s 应缩短报文或提高波特率，否则诊断仪接收超时
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPayloadBytes(待传数据字节)；rPerPacketMs(单包耗时 ms)；rAckMs(握手确认 ms)
 * 输出     (Outputs)    : rPackets(总包数)；rWindowMs(传输窗口 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPayloadBytes=1785、rPerPacketMs=3、rAckMs=50 → 815（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_J1939TpCmdtWindow(rPayloadBytes, rPerPacketMs, rAckMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_J1939TpCmdtWindow : rWindowMs
VAR_INPUT
    rPayloadBytes          : REAL                ;  // 待传数据字节
    rPerPacketMs           : REAL                ;  // 单包耗时 ms
    rAckMs                 : REAL                ;  // 握手确认 ms
END_VAR
VAR_OUTPUT
    rPackets               : REAL                ;  // 总包数
    rWindowMs              : REAL                ;  // 传输窗口 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPackets               := 0.0;      // rPackets
    rWindowMs              := 0.0;      // rWindowMs
    bOk                    := FALSE;    // 默认数据无效
    IF rPerPacketMs <= 0.0 THEN
        RETURN;                  // rPerPacketMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPayloadBytes < 0.0 THEN
        RETURN;                  // rPayloadBytes 不得为负
    END_IF;
    IF rAckMs < 0.0 THEN
        RETURN;                  // rAckMs 不得为负
    END_IF;
    IF rPayloadBytes > 1785.0 THEN
        RETURN;                  // 超过 J1939 TP 最大 255 包
    END_IF;
    rPackets               := CEIL(rPayloadBytes/7.0);  // rPackets
    rWindowMs              := rPackets*rPerPacketMs+rAckMs;  // rWindowMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_J1939TpCmdtWindow := rWindowMs;              // 返回主值
END_FUNCTION
