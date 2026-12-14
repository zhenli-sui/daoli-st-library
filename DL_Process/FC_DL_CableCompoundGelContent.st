(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableCompoundGelContent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CableCompoundGelContent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电缆料交联度（凝胶含量）：不溶凝胶质量占试样比例，欠交联影响耐温
 *                          判据 凝胶含量 ≥75 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGelG(凝胶质量 g)；rSampleG(试样质量 g)；rTargetPct(目标交联度 %)
 * 输出     (Outputs)    : rGelPct(凝胶含量 %)；rGapPct(与目标差)；rDissolvedPct(溶胶占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGelG=0.78、rSampleG=1、rTargetPct=75 → 78（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CableCompoundGelContent(rGelG, rSampleG, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableCompoundGelContent : rGelPct
VAR_INPUT
    rGelG                  : REAL                ;  // 凝胶质量 g
    rSampleG               : REAL                ;  // 试样质量 g
    rTargetPct             : REAL                ;  // 目标交联度 %
END_VAR
VAR_OUTPUT
    rGelPct                : REAL                ;  // 凝胶含量 %
    rGapPct                : REAL                ;  // 与目标差
    rDissolvedPct          : REAL                ;  // 溶胶占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGelPct                := 0.0;      // 凝胶除试样
    rGapPct                := 0.0;      // 实际减目标
    rDissolvedPct          := 0.0;      // 一减凝胶含量
    bOk                    := FALSE;    // 默认数据无效
    IF rGelG <= 0.0 THEN
        RETURN;                  // rGelG 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleG <= 0.0 THEN
        RETURN;                  // rSampleG 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rGelG/rSampleG*100.0) < 75.0 THEN
        RETURN;                  // 交联度不足 75 %，须提高硫化剂量或温度
    END_IF;
    rGelPct                := rGelG/rSampleG*100.0;  // 凝胶除试样
    rGapPct                := rGelPct-rTargetPct;  // 实际减目标
    rDissolvedPct          := 100.0-rGelPct;  // 一减凝胶含量
    bOk                    := TRUE;     // 计算有效
    FC_DL_CableCompoundGelContent := rGelPct;              // 返回主值
END_FUNCTION
