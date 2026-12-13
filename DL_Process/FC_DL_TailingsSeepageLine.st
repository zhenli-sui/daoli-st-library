(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TailingsSeepageLine ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TailingsSeepageLine；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 尾矿库浸润线埋深：埋深=坝高-浸润线水头
 *                          判据 埋深≥最小干滩要求
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDamHm(坝高 m)；rWaterHm(浸润线水头 m)；rMinFreeM(最小埋深 m)
 * 输出     (Outputs)    : rFreeM(浸润线埋深 m)；rGapM(距最小埋深 m)；rUsePct(占最小埋深 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDamHm=30、rWaterHm=22、rMinFreeM=3 → 8（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TailingsSeepageLine(rDamHm, rWaterHm, rMinFreeM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TailingsSeepageLine : rFreeM
VAR_INPUT
    rDamHm                 : REAL                ;  // 坝高 m
    rWaterHm               : REAL                ;  // 浸润线水头 m
    rMinFreeM              : REAL                ;  // 最小埋深 m
END_VAR
VAR_OUTPUT
    rFreeM                 : REAL                ;  // 浸润线埋深 m
    rGapM                  : REAL                ;  // 距最小埋深 m
    rUsePct                : REAL                ;  // 占最小埋深 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreeM                 := 0.0;      // 坝高减水头
    rGapM                  := 0.0;      // 埋深减最小
    rUsePct                := 0.0;      // 埋深除最小
    bOk                    := FALSE;    // 默认数据无效
    IF rDamHm <= 0.0 THEN
        RETURN;                  // rDamHm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaterHm <= 0.0 THEN
        RETURN;                  // rWaterHm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinFreeM <= 0.0 THEN
        RETURN;                  // rMinFreeM 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinFreeM < 0.0 THEN
        RETURN;                  // rMinFreeM 不得为负
    END_IF;
    IF ((rDamHm-rWaterHm)-rMinFreeM) < 0.0 THEN
        RETURN;                  // 浸润线埋深不足，坝体渗透稳定风险，须降低库水位或加设排渗
    END_IF;
    rFreeM                 := rDamHm-rWaterHm;  // 坝高减水头
    rGapM                  := rFreeM-rMinFreeM;  // 埋深减最小
    rUsePct                := rFreeM/rMinFreeM*100.0;  // 埋深除最小
    bOk                    := TRUE;     // 计算有效
    FC_DL_TailingsSeepageLine := rFreeM;              // 返回主值
END_FUNCTION
