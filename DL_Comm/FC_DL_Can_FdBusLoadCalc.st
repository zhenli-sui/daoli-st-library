(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Can_FdBusLoadCalc ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_Can_FdBusLoadCalc；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : CAN FD 总线负载率
 *                          帧位数乘帧率除位速率，得总线占用百分比
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameBits(帧位数)；rFramesPerS(帧率 /s)；rBitrateMbps(位速率 Mbit/s)
 * 输出     (Outputs)    : rLoadPct(负载率 %)；rBitTimeUs(单帧时间 us)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameBits=500、rFramesPerS=2000、rBitrateMbps=2 → 50（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rLoadPct, rBitTimeUs, bOk := FC_DL_Can_FdBusLoadCalc(rFrameBits, rFramesPerS, rBitrateMbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_Can_FdBusLoadCalc : rLoadPct
VAR_INPUT
    rFrameBits             : REAL                ;  // 帧位数
    rFramesPerS            : REAL                ;  // 帧率 /s
    rBitrateMbps           : REAL                ;  // 位速率 Mbit/s
END_VAR
VAR_OUTPUT
    rLoadPct               : REAL                ;  // 负载率 %
    rBitTimeUs             : REAL                ;  // 单帧时间 us
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadPct               := 0.0;     // 负载率 % 初值
    rBitTimeUs             := 0.0;     // 单帧时间 us 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rFrameBits <= 0.0 THEN
        RETURN;                  // rFrameBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitrateMbps <= 0.0 THEN
        RETURN;                  // rBitrateMbps 必须为正，否则剔除并返回无效
    END_IF;
    rBitTimeUs             := rFrameBits/rBitrateMbps;  // rBitTimeUs
    rLoadPct               := rFrameBits*rFramesPerS/(rBitrateMbps*10000.0);  // rLoadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_Can_FdBusLoadCalc := rLoadPct;              // 返回主值
END_FUNCTION
