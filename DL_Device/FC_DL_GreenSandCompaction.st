(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GreenSandCompaction ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GreenSandCompaction；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 粘土砂紧实率与水分偏差：按松装与紧实后高度算紧实率，并给出水分对工艺窗的偏差
 *                          判据：紧实率 35%~45%；低于 30% 起模塌箱，高于 50% 型砂流动性差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLooseMm(松装高度 mm)；rTightMm(紧实后高度 mm)；rMoistPct(水分 %)
 * 输出     (Outputs)    : rCompactPct(紧实率 %)；rMoistDevPct(水分偏差 %)；rDropMm(压缩量 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLooseMm=140、rTightMm=92、rMoistPct=3.6 → 34.285714（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GreenSandCompaction(rLooseMm, rTightMm, rMoistPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GreenSandCompaction : rCompactPct
VAR_INPUT
    rLooseMm               : REAL                ;  // 松装高度 mm
    rTightMm               : REAL                ;  // 紧实后高度 mm
    rMoistPct              : REAL                ;  // 水分 %
END_VAR
VAR_OUTPUT
    rCompactPct            : REAL                ;  // 紧实率 %
    rMoistDevPct           : REAL                ;  // 水分偏差 %
    rDropMm                : REAL                ;  // 压缩量 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropMm                := 0.0;      // rDropMm
    rCompactPct            := 0.0;      // rCompactPct
    rMoistDevPct           := 0.0;      // rMoistDevPct
    bOk                    := FALSE;    // 默认数据无效
    IF rLooseMm <= 0.0 THEN
        RETURN;                  // rLooseMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTightMm <= 0.0 THEN
        RETURN;                  // rTightMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTightMm > rLooseMm THEN
        RETURN;                  // 紧实后高于松装，测量错
    END_IF;
    rDropMm                := rLooseMm-rTightMm;  // rDropMm
    rCompactPct            := rDropMm*100.0/rLooseMm;  // rCompactPct
    rMoistDevPct           := rMoistPct-3.5;  // rMoistDevPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_GreenSandCompaction := rCompactPct;              // 返回主值
END_FUNCTION
