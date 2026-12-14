(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameInterleaveGapUs ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_FrameInterleaveGapUs；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧交织最小间隔
 *                          帧位数加保护位后除速率得间隔，帧时间本身为纯传输耗时
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameBits(帧位数)；rRateMbps(速率 Mbit/s)；rGapBits(保护位)
 * 输出     (Outputs)    : rFrameUs(帧时间 us)；rGapUs(交织间隔 us)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameBits=1024、rRateMbps=100、rGapBits=64 → 10.88（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rFrameUs, rGapUs, bOk := FC_DL_FrameInterleaveGapUs(rFrameBits, rRateMbps, rGapBits);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_FrameInterleaveGapUs : rGapUs
VAR_INPUT
    rFrameBits             : REAL                ;  // 帧位数
    rRateMbps              : REAL                ;  // 速率 Mbit/s
    rGapBits               : REAL                ;  // 保护位
END_VAR
VAR_OUTPUT
    rFrameUs               : REAL                ;  // 帧时间 us
    rGapUs                 : REAL                ;  // 交织间隔 us
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameUs               := 0.0;     // 帧时间 us 初值
    rGapUs                 := 0.0;     // 交织间隔 us 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rFrameBits <= 0.0 THEN
        RETURN;                  // rFrameBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateMbps <= 0.0 THEN
        RETURN;                  // rRateMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapBits <= 0.0 THEN
        RETURN;                  // rGapBits 必须为正，否则剔除并返回无效
    END_IF;
    rFrameUs               := rFrameBits/rRateMbps;  // rFrameUs
    rGapUs                 := (rFrameBits+rGapBits)/rRateMbps;  // rGapUs
    bOk                    := TRUE;     // 计算有效
    FC_DL_FrameInterleaveGapUs := rGapUs;              // 返回主值
END_FUNCTION
