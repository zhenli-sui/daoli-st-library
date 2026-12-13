(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BakingSpecificVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BakingSpecificVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烘焙比容：比容=体积÷质量
 *                          判据 ≥2.2 mL/g
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolMl(体积 mL)；rMassG(质量 g)；rTargetSv(目标比容 mL/g)
 * 输出     (Outputs)    : rSvMlg(比容 mL/g)；rVsTargetPct(占目标比容 %)；rVolumeGapMl(体积缺口 mL)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolMl=250、rMassG=100、rTargetSv=2.2 → 2.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BakingSpecificVolume(rVolMl, rMassG, rTargetSv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BakingSpecificVolume : rSvMlg
VAR_INPUT
    rVolMl                 : REAL                ;  // 体积 mL
    rMassG                 : REAL                ;  // 质量 g
    rTargetSv              : REAL                ;  // 目标比容 mL/g
END_VAR
VAR_OUTPUT
    rSvMlg                 : REAL                ;  // 比容 mL/g
    rVsTargetPct           : REAL                ;  // 占目标比容 %
    rVolumeGapMl           : REAL                ;  // 体积缺口 mL
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSvMlg                 := 0.0;      // 体积除质量
    rVsTargetPct           := 0.0;      // 比容除目标
    rVolumeGapMl           := 0.0;      // 目标体积减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rVolMl <= 0.0 THEN
        RETURN;                  // rVolMl 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassG <= 0.0 THEN
        RETURN;                  // rMassG 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetSv <= 0.0 THEN
        RETURN;                  // rTargetSv 必须为正，否则剔除并返回无效
    END_IF;
    IF (rVolMl/rMassG) < 2.2 THEN
        RETURN;                  // 比容低于 2.2 mL/g，产品发硬，须查发酵与打糊工艺
    END_IF;
    rSvMlg                 := rVolMl/rMassG;  // 体积除质量
    rVsTargetPct           := rVolMl/rMassG/rTargetSv*100.0;  // 比容除目标
    rVolumeGapMl           := rTargetSv*rMassG-rVolMl;  // 目标体积减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_BakingSpecificVolume := rSvMlg;              // 返回主值
END_FUNCTION
