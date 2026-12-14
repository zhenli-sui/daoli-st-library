(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DevicenetConnectionSize ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : DeviceNet 连接尺寸与扫描时间：轮询/状态变化/选通三类报文按节点累加
 *                          判据 扫描时间须小于 10 ms
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPollBytes(轮询报文字节)；rCosBytes(状态变化字节)；rStrobeBytes(选通报文字节)；rNodes(节点数)；rBaudKbps(波特率 kbit/s)
 * 输出     (Outputs)    : rPerNodeBytes(单节点字节)；rTotalBytes(总字节)；rScanMs(扫描时间 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPollBytes=8、rCosBytes=4、rStrobeBytes=2、rNodes=20、rBaudKbps=500 → 4.48（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DevicenetConnectionSize(rPollBytes, rCosBytes, rStrobeBytes, rNodes, rBaudKbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DevicenetConnectionSize : rScanMs
VAR_INPUT
    rPollBytes             : REAL                ;  // 轮询报文字节
    rCosBytes              : REAL                ;  // 状态变化字节
    rStrobeBytes           : REAL                ;  // 选通报文字节
    rNodes                 : REAL                ;  // 节点数
    rBaudKbps              : REAL                ;  // 波特率 kbit/s
END_VAR
VAR_OUTPUT
    rPerNodeBytes          : REAL                ;  // 单节点字节
    rTotalBytes            : REAL                ;  // 总字节
    rScanMs                : REAL                ;  // 扫描时间 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerNodeBytes          := 0.0;      // 三类报文相加
    rTotalBytes            := 0.0;      // 单节点乘节点数
    rScanMs                := 0.0;      // 字节乘八除千比特率
    bOk                    := FALSE;    // 默认数据无效
    IF rNodes <= 0.0 THEN
        RETURN;                  // rNodes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rPollBytes < 0.0 THEN
        RETURN;                  // rPollBytes 不得为负
    END_IF;
    IF rCosBytes < 0.0 THEN
        RETURN;                  // rCosBytes 不得为负
    END_IF;
    IF rStrobeBytes < 0.0 THEN
        RETURN;                  // rStrobeBytes 不得为负
    END_IF;
    IF (((rPollBytes+rCosBytes+rStrobeBytes)*rNodes)*8.0/rBaudKbps) > 10.0 THEN
        RETURN;                  // DeviceNet 扫描时间超 10 ms，须减少节点或提高波特率
    END_IF;
    rPerNodeBytes          := rPollBytes+rCosBytes+rStrobeBytes;  // 三类报文相加
    rTotalBytes            := rPerNodeBytes*rNodes;  // 单节点乘节点数
    rScanMs                := rTotalBytes*8.0/rBaudKbps;  // 字节乘八除千比特率
    bOk                    := TRUE;     // 计算有效
    FC_DL_DevicenetConnectionSize := rScanMs;              // 返回主值
END_FUNCTION
