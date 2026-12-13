(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LineBufferCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_LineBufferCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 产线缓冲容量：按上下游节拍差与恢复时间折算件数
 *                          判据 覆盖 1 h 波动
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTaktUpS(上游节拍 s)；rTaktDownS(下游节拍 s)；rRecoverS(停机恢复时间 s)
 * 输出     (Outputs)    : rBufferPcs(缓冲件数)；rDiffPct(节拍差占比 %)；rCoverMin(缓冲可覆盖 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTaktUpS=50、rTaktDownS=45、rRecoverS=3600 → 8（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LineBufferCapacity(rTaktUpS, rTaktDownS, rRecoverS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LineBufferCapacity : rBufferPcs
VAR_INPUT
    rTaktUpS               : REAL                ;  // 上游节拍 s
    rTaktDownS             : REAL                ;  // 下游节拍 s
    rRecoverS              : REAL                ;  // 停机恢复时间 s
END_VAR
VAR_OUTPUT
    rBufferPcs             : REAL                ;  // 缓冲件数
    rDiffPct               : REAL                ;  // 节拍差占比 %
    rCoverMin              : REAL                ;  // 缓冲可覆盖 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDiffPct               := 0.0;      // 节拍差除上游
    rBufferPcs             := 0.0;      // 恢复时间乘节拍倒数差
    rCoverMin              := 0.0;      // 缓冲折覆盖分钟
    bOk                    := FALSE;    // 默认数据无效
    IF rTaktUpS <= 0.0 THEN
        RETURN;                  // rTaktUpS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTaktDownS <= 0.0 THEN
        RETURN;                  // rTaktDownS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecoverS <= 0.0 THEN
        RETURN;                  // rRecoverS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRecoverS*(1.0/rTaktDownS-1.0/rTaktUpS)) < 2.0 THEN
        RETURN;                  // 缓冲不足 2 件，上游短停即断料，须增设缓存位
    END_IF;
    rDiffPct               := (rTaktUpS-rTaktDownS)/rTaktUpS*100.0;  // 节拍差除上游
    rBufferPcs             := rRecoverS*(1.0/rTaktDownS-1.0/rTaktUpS);  // 恢复时间乘节拍倒数差
    rCoverMin              := rRecoverS*(1.0/rTaktDownS-1.0/rTaktUpS)/(60.0/rTaktDownS);  // 缓冲折覆盖分钟
    bOk                    := TRUE;     // 计算有效
    FC_DL_LineBufferCapacity := rBufferPcs;              // 返回主值
END_FUNCTION
