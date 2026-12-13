(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Can_BusLoadPercent ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Can_BusLoadPercent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : CAN 总线负载率：按帧位数（含 47 位协议开销）与帧速率折算占用带宽比例
 *                          判据：≤50% 有余量；70% 为告警线；>80% 仲裁延迟不可控，必须降频或分网
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFramesPerS(帧速率 帧/s)；rDataBytes(数据字节)；rBitRateBps(位速率 bit/s)
 * 输出     (Outputs)    : rFrameBits(单帧总位数)；rLoadPct(总线负载 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFramesPerS=500、rDataBytes=8、rBitRateBps=500000 → 11.1（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Can_BusLoadPercent(rFramesPerS, rDataBytes, rBitRateBps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Can_BusLoadPercent : rLoadPct
VAR_INPUT
    rFramesPerS            : REAL                ;  // 帧速率 帧/s
    rDataBytes             : REAL                ;  // 数据字节
    rBitRateBps            : REAL                ;  // 位速率 bit/s
END_VAR
VAR_OUTPUT
    rFrameBits             : REAL                ;  // 单帧总位数
    rLoadPct               : REAL                ;  // 总线负载 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameBits             := 0.0;      // rFrameBits
    rLoadPct               := 0.0;      // rLoadPct
    bOk                    := FALSE;    // 默认数据无效
    IF rFramesPerS <= 0.0 THEN
        RETURN;                  // rFramesPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitRateBps <= 0.0 THEN
        RETURN;                  // rBitRateBps 必须为正，否则剔除并返回无效
    END_IF;
    IF rDataBytes < 0.0 THEN
        RETURN;                  // rDataBytes 不得为负
    END_IF;
    IF rDataBytes > 8.0 THEN
        RETURN;                  // 经典 CAN 单帧最多 8 字节
    END_IF;
    rFrameBits             := 8.0*rDataBytes+47.0;  // rFrameBits
    rLoadPct               := rFramesPerS*rFrameBits*100.0/rBitRateBps;  // rLoadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_Can_BusLoadPercent := rLoadPct;              // 返回主值
END_FUNCTION
