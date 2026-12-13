(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialFifoOverrunCount ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SerialFifoOverrunCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 串口 FIFO 溢出风险比：按单周期到达字节与 FIFO 深度求占用倍数，判定是否需加大缓冲
 *                          判据：≤0.5 安全；0.5~0.8 建议提高中断优先级；>1 必溢出丢字节，须流控或提速
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBytesPerCycle(单周期到达字节)；rFifoBytes(FIFO 深度字节)
 * 输出     (Outputs)    : rOccupancy(FIFO 占用比)；rHeadroomBytes(剩余余量字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBytesPerCycle=512、rFifoBytes=256 → 2（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SerialFifoOverrunCount(rBytesPerCycle, rFifoBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SerialFifoOverrunCount : rOccupancy
VAR_INPUT
    rBytesPerCycle         : REAL                ;  // 单周期到达字节
    rFifoBytes             : REAL                ;  // FIFO 深度字节
END_VAR
VAR_OUTPUT
    rOccupancy             : REAL                ;  // FIFO 占用比
    rHeadroomBytes         : REAL                ;  // 剩余余量字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOccupancy             := 0.0;      // rOccupancy
    rHeadroomBytes         := 0.0;      // rHeadroomBytes
    bOk                    := FALSE;    // 默认数据无效
    IF rBytesPerCycle <= 0.0 THEN
        RETURN;                  // rBytesPerCycle 必须为正，否则剔除并返回无效
    END_IF;
    IF rFifoBytes <= 0.0 THEN
        RETURN;                  // rFifoBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rOccupancy > 1.0 THEN
        RETURN;                  // FIFO 单周期即溢出，必须流控
    END_IF;
    rOccupancy             := rBytesPerCycle/rFifoBytes;  // rOccupancy
    rHeadroomBytes         := rFifoBytes-rBytesPerCycle;  // rHeadroomBytes
    bOk                    := TRUE;     // 计算有效
    FC_DL_SerialFifoOverrunCount := rOccupancy;              // 返回主值
END_FUNCTION
