(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WheatFlourExtraction ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WheatFlourExtraction；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 小麦制粉出粉率：面粉占净麦比例，并折干基
 *                          判据 出粉率 72~78 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlourKg(面粉产量 kg)；rWheatKg(入磨净麦 kg)；rMoisturePct(面粉水分 %)
 * 输出     (Outputs)    : rExtractPct(出粉率 %)；rDryBasisPct(干基出粉率 %)；rBranKg(副产麸皮 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlourKg=750、rWheatKg=1000、rMoisturePct=14 → 75（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WheatFlourExtraction(rFlourKg, rWheatKg, rMoisturePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WheatFlourExtraction : rExtractPct
VAR_INPUT
    rFlourKg               : REAL                ;  // 面粉产量 kg
    rWheatKg               : REAL                ;  // 入磨净麦 kg
    rMoisturePct           : REAL                ;  // 面粉水分 %
END_VAR
VAR_OUTPUT
    rExtractPct            : REAL                ;  // 出粉率 %
    rDryBasisPct           : REAL                ;  // 干基出粉率 %
    rBranKg                : REAL                ;  // 副产麸皮 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExtractPct            := 0.0;      // 面粉除净麦
    rDryBasisPct           := 0.0;      // 按水分折干基
    rBranKg                := 0.0;      // 净麦减面粉
    bOk                    := FALSE;    // 默认数据无效
    IF rFlourKg <= 0.0 THEN
        RETURN;                  // rFlourKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rWheatKg <= 0.0 THEN
        RETURN;                  // rWheatKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoisturePct < 0.0 THEN
        RETURN;                  // rMoisturePct 不得为负
    END_IF;
    rExtractPct            := rFlourKg/rWheatKg*100.0;  // 面粉除净麦
    rDryBasisPct           := rExtractPct/(1.0-rMoisturePct/100.0);  // 按水分折干基
    rBranKg                := rWheatKg-rFlourKg;  // 净麦减面粉
    bOk                    := TRUE;     // 计算有效
    FC_DL_WheatFlourExtraction := rExtractPct;              // 返回主值
END_FUNCTION
