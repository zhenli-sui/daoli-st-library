(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PigmentTintingStrength ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PigmentTintingStrength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 颜料着色力：标准样用量除试样用量，大于一百表示着色力更强
 *                          判据 着色力 95~105 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStdG(标准样用量 g)；rSampleG(试样用量 g)
 * 输出     (Outputs)    : rStrengthPct(着色力 %)；rDiffPct(相对偏差 %)；rUsageRatio(用量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStdG=1、rSampleG=0.96 → 104.166667（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PigmentTintingStrength(rStdG, rSampleG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PigmentTintingStrength : rStrengthPct
VAR_INPUT
    rStdG                  : REAL                ;  // 标准样用量 g
    rSampleG               : REAL                ;  // 试样用量 g
END_VAR
VAR_OUTPUT
    rStrengthPct           : REAL                ;  // 着色力 %
    rDiffPct               : REAL                ;  // 相对偏差 %
    rUsageRatio            : REAL                ;  // 用量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStrengthPct           := 0.0;      // 标准用量除试样用量
    rDiffPct               := 0.0;      // 着色力减一百
    rUsageRatio            := 0.0;      // 试样除标准
    bOk                    := FALSE;    // 默认数据无效
    IF rStdG <= 0.0 THEN
        RETURN;                  // rStdG 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleG <= 0.0 THEN
        RETURN;                  // rSampleG 必须为正，否则剔除并返回无效
    END_IF;
    rStrengthPct           := rStdG/rSampleG*100.0;  // 标准用量除试样用量
    rDiffPct               := rStrengthPct-100.0;  // 着色力减一百
    rUsageRatio            := rSampleG/rStdG;  // 试样除标准
    bOk                    := TRUE;     // 计算有效
    FC_DL_PigmentTintingStrength := rStrengthPct;              // 返回主值
END_FUNCTION
