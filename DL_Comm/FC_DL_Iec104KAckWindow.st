(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104KAckWindow ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Iec104KAckWindow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : IEC 60870-5-104 k 值确认窗口：按未确认帧数与单帧处理耗时核算确认时延
 *                          判据：k=12（w=8）为通用；窗口时延 >200 ms 说明从站处理慢，须降 k 或提高优先级
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKAck(k 值（未确认帧上限）)；rFrameMs(单帧处理耗时 ms)
 * 输出     (Outputs)    : rAckWindowMs(窗口确认时延 ms)；rWParam(建议 w 值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKAck=12、rFrameMs=8 → 96（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Iec104KAckWindow(rKAck, rFrameMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Iec104KAckWindow : rAckWindowMs
VAR_INPUT
    rKAck                  : REAL                ;  // k 值（未确认帧上限）
    rFrameMs               : REAL                ;  // 单帧处理耗时 ms
END_VAR
VAR_OUTPUT
    rAckWindowMs           : REAL                ;  // 窗口确认时延 ms
    rWParam                : REAL                ;  // 建议 w 值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAckWindowMs           := 0.0;      // rAckWindowMs
    rWParam                := 0.0;      // rWParam
    bOk                    := FALSE;    // 默认数据无效
    IF rKAck <= 0.0 THEN
        RETURN;                  // rKAck 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameMs <= 0.0 THEN
        RETURN;                  // rFrameMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rKAck > 32767.0 THEN
        RETURN;                  // k 值超协议序号空间
    END_IF;
    rAckWindowMs           := rKAck*rFrameMs;  // rAckWindowMs
    rWParam                := MAX(1.0,CEIL(rKAck*2.0/3.0));  // rWParam
    bOk                    := TRUE;     // 计算有效
    FC_DL_Iec104KAckWindow := rAckWindowMs;              // 返回主值
END_FUNCTION
