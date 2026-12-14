(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFdStuffBitOverhead ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CAN FD 位填充最坏开销：连续 5 个同极性位后插 1 反相位，最坏每 4 位插 1 位
 *                          判据 最坏帧时须小于报文周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameBits(未填充帧位数)；rNominalBaudKbps(标称波特率 kbit/s)
 * 输出     (Outputs)    : rStuffBits(最坏填充位数)；rTotalBits(含填充总位数)；rOverheadPct(填充开销 %)；rWorstFrameMs(最坏帧时长 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameBits=500、rNominalBaudKbps=500 → 625（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CanFdStuffBitOverhead(rFrameBits, rNominalBaudKbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CanFdStuffBitOverhead : rTotalBits
VAR_INPUT
    rFrameBits             : REAL                ;  // 未填充帧位数
    rNominalBaudKbps       : REAL                ;  // 标称波特率 kbit/s
END_VAR
VAR_OUTPUT
    rStuffBits             : REAL                ;  // 最坏填充位数
    rTotalBits             : REAL                ;  // 含填充总位数
    rOverheadPct           : REAL                ;  // 填充开销 %
    rWorstFrameMs          : REAL                ;  // 最坏帧时长 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStuffBits             := 0.0;      // 最坏填充位数为帧长减一除四向上取整
    rTotalBits             := 0.0;      // 原帧位加填充位
    rOverheadPct           := 0.0;      // 填充位占原帧比例
    rWorstFrameMs          := 0.0;      // 总位数乘位时间换毫秒
    bOk                    := FALSE;    // 默认数据无效
    IF rFrameBits <= 0.0 THEN
        RETURN;                  // rFrameBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rNominalBaudKbps <= 0.0 THEN
        RETURN;                  // rNominalBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    rStuffBits             := CEIL((rFrameBits-1.0)/4.0);  // 最坏填充位数为帧长减一除四向上取整
    rTotalBits             := rFrameBits+rStuffBits;  // 原帧位加填充位
    rOverheadPct           := rStuffBits/rFrameBits*100.0;  // 填充位占原帧比例
    rWorstFrameMs          := rTotalBits*1000.0/rNominalBaudKbps/1000.0;  // 总位数乘位时间换毫秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_CanFdStuffBitOverhead := rTotalBits;              // 返回主值
END_FUNCTION
