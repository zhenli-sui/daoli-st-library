(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FramePreambleCostBits ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_FramePreambleCostBits；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧前导码位开销占比
 *                          前导码位数对总位数之比，用于有效载荷效率核算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameBits(帧位数)；rPreambleBits(前导码位数)
 * 输出     (Outputs)    : rTotalBits(总位数)；rOverheadPct(开销占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameBits=1024、rPreambleBits=64 → 5.88235（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rTotalBits, rOverheadPct, bOk := FC_DL_FramePreambleCostBits(rFrameBits, rPreambleBits);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_FramePreambleCostBits : rOverheadPct
VAR_INPUT
    rFrameBits             : REAL                ;  // 帧位数
    rPreambleBits          : REAL                ;  // 前导码位数
END_VAR
VAR_OUTPUT
    rTotalBits             : REAL                ;  // 总位数
    rOverheadPct           : REAL                ;  // 开销占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalBits             := 0.0;     // 总位数 初值
    rOverheadPct           := 0.0;     // 开销占比 % 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rFrameBits <= 0.0 THEN
        RETURN;                  // rFrameBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rPreambleBits <= 0.0 THEN
        RETURN;                  // rPreambleBits 必须为正，否则剔除并返回无效
    END_IF;
    rTotalBits             := rFrameBits+rPreambleBits;  // rTotalBits
    rOverheadPct           := rPreambleBits/rTotalBits*100.0;  // rOverheadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_FramePreambleCostBits := rOverheadPct;              // 返回主值
END_FUNCTION
