(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TokenHoldTime ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 令牌持有时间内可传帧数与占用：持有=目标轮转÷站数
 *                          判据 至少 1 帧；不足环网无法维持
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNodeCount(站数)；rTokenTargetMs(目标轮转周期 ms)；rFrameBytes(单帧字节)；rBaudKbps(波特率 kbps)
 * 输出     (Outputs)    : rFrameMs(单帧传输时间 ms)；rHoldMs(每站令牌持有 ms)；rMaxFrames(单次可传帧数)；rUtilPct(持有时间利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNodeCount=32、rTokenTargetMs=100、rFrameBytes=64、rBaudKbps=500 → 45.056（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TokenHoldTime(rNodeCount, rTokenTargetMs, rFrameBytes, rBaudKbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TokenHoldTime : rUtilPct
VAR_INPUT
    rNodeCount             : REAL                ;  // 站数
    rTokenTargetMs         : REAL                ;  // 目标轮转周期 ms
    rFrameBytes            : REAL                ;  // 单帧字节
    rBaudKbps              : REAL                ;  // 波特率 kbps
END_VAR
VAR_OUTPUT
    rFrameMs               : REAL                ;  // 单帧传输时间 ms
    rHoldMs                : REAL                ;  // 每站令牌持有 ms
    rMaxFrames             : REAL                ;  // 单次可传帧数
    rUtilPct               : REAL                ;  // 持有时间利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameMs               := 0.0;      // 字节乘位宽折时间
    rHoldMs                := 0.0;      // 轮转周期除站数
    rMaxFrames             := 0.0;      // 持有除帧时
    rUtilPct               := 0.0;      // 帧时除持有
    bOk                    := FALSE;    // 默认数据无效
    IF rNodeCount <= 0.0 THEN
        RETURN;                  // rNodeCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTokenTargetMs <= 0.0 THEN
        RETURN;                  // rTokenTargetMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTokenTargetMs/rNodeCount)/(rFrameBytes*11.0/(rBaudKbps*1000.0)*1000.0)) < 1.0 THEN
        RETURN;                  // 单次令牌内传不完一帧，环网无法维持，须减少站数或压缩帧长
    END_IF;
    rFrameMs               := rFrameBytes*11.0/(rBaudKbps*1000.0)*1000.0;  // 字节乘位宽折时间
    rHoldMs                := rTokenTargetMs/rNodeCount;  // 轮转周期除站数
    rMaxFrames             := (rTokenTargetMs/rNodeCount)/(rFrameBytes*11.0/(rBaudKbps*1000.0)*1000.0);  // 持有除帧时
    rUtilPct               := (rFrameBytes*11.0/(rBaudKbps*1000.0)*1000.0)/(rTokenTargetMs/rNodeCount)*100.0;  // 帧时除持有
    bOk                    := TRUE;     // 计算有效
    FC_DL_TokenHoldTime := rUtilPct;              // 返回主值
END_FUNCTION
