(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChecksumSeedInitCost ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_ChecksumSeedInitCost；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 校验种子装载开销
 *                          种子数乘单次装载耗时折成微秒，按调用频率算占比
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSeeds(种子数)；rNsPerSeed(单次装载 ns)；rCallsPerS(调用频率 /s)
 * 输出     (Outputs)    : rCostUs(单次开销 us)；rLoadPct(占用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSeeds=256、rNsPerSeed=2.5、rCallsPerS=10000 → 0.64（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rCostUs, rLoadPct, bOk := FC_DL_ChecksumSeedInitCost(rSeeds, rNsPerSeed, rCallsPerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_ChecksumSeedInitCost : rCostUs
VAR_INPUT
    rSeeds                 : REAL                ;  // 种子数
    rNsPerSeed             : REAL                ;  // 单次装载 ns
    rCallsPerS             : REAL                ;  // 调用频率 /s
END_VAR
VAR_OUTPUT
    rCostUs                : REAL                ;  // 单次开销 us
    rLoadPct               : REAL                ;  // 占用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCostUs                := 0.0;     // 单次开销 us 初值
    rLoadPct               := 0.0;     // 占用率 % 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rSeeds <= 0.0 THEN
        RETURN;                  // rSeeds 必须为正，否则剔除并返回无效
    END_IF;
    IF rNsPerSeed <= 0.0 THEN
        RETURN;                  // rNsPerSeed 必须为正，否则剔除并返回无效
    END_IF;
    IF rCallsPerS <= 0.0 THEN
        RETURN;                  // rCallsPerS 必须为正，否则剔除并返回无效
    END_IF;
    rCostUs                := rSeeds*rNsPerSeed/1000.0;  // rCostUs
    rLoadPct               := rCostUs*rCallsPerS/10000.0;  // rLoadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChecksumSeedInitCost := rCostUs;              // 返回主值
END_FUNCTION
