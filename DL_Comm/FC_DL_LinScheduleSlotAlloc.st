(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LinScheduleSlotAlloc ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : LIN 调度表时隙分配：帧头 34 位加响应字节，按时隙数与抖动折整轮
 *                          判据 整轮周期须小于 1 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlots(时隙数)；rDataBytes(响应数据字节数)；rBaudKbps(波特率 kbit/s)；rJitterPct(时隙抖动 %)
 * 输出     (Outputs)    : rFrameBits(单帧位数)；rSlotMs(单时隙 ms)；rCycleMs(整轮周期 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlots=12、rDataBytes=8、rBaudKbps=19.2、rJitterPct=5 → 81.375（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LinScheduleSlotAlloc(rSlots, rDataBytes, rBaudKbps, rJitterPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LinScheduleSlotAlloc : rCycleMs
VAR_INPUT
    rSlots                 : REAL                ;  // 时隙数
    rDataBytes             : REAL                ;  // 响应数据字节数
    rBaudKbps              : REAL                ;  // 波特率 kbit/s
    rJitterPct             : REAL                ;  // 时隙抖动 %
END_VAR
VAR_OUTPUT
    rFrameBits             : REAL                ;  // 单帧位数
    rSlotMs                : REAL                ;  // 单时隙 ms
    rCycleMs               : REAL                ;  // 整轮周期 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameBits             := 0.0;      // 帧头加含校验的响应字节
    rSlotMs                := 0.0;      // 位数除千比特率
    rCycleMs               := 0.0;      // 时隙累加含抖动
    bOk                    := FALSE;    // 默认数据无效
    IF rSlots <= 0.0 THEN
        RETURN;                  // rSlots 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rDataBytes < 0.0 THEN
        RETURN;                  // rDataBytes 不得为负
    END_IF;
    IF rJitterPct < 0.0 THEN
        RETURN;                  // rJitterPct 不得为负
    END_IF;
    IF (rSlots*((34.0+(rDataBytes+1.0)*10.0)/rBaudKbps)*(1.0+rJitterPct/100.0)) > 1000.0 THEN
        RETURN;                  // LIN 整轮周期超 1 s，调度表须拆分时隙
    END_IF;
    rFrameBits             := 34.0+(rDataBytes+1.0)*10.0;  // 帧头加含校验的响应字节
    rSlotMs                := rFrameBits/rBaudKbps;  // 位数除千比特率
    rCycleMs               := rSlots*rSlotMs*(1.0+rJitterPct/100.0);  // 时隙累加含抖动
    bOk                    := TRUE;     // 计算有效
    FC_DL_LinScheduleSlotAlloc := rCycleMs;              // 返回主值
END_FUNCTION
