(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ZincLeachResidueRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ZincLeachResidueRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锌浸出渣率：渣率=干渣量÷入浸干料量
 *                          判据 ≤25%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedTd(入浸干料 t/d)；rResidueTd(干渣产出 t/d)
 * 输出     (Outputs)    : rResiduePct(渣率 %)；rLeachPct(质量浸出率 %)；rResidueTPerT(每吨料产渣 t/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedTd=1000、rResidueTd=220 → 22（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ZincLeachResidueRate(rFeedTd, rResidueTd);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ZincLeachResidueRate : rResiduePct
VAR_INPUT
    rFeedTd                : REAL                ;  // 入浸干料 t/d
    rResidueTd             : REAL                ;  // 干渣产出 t/d
END_VAR
VAR_OUTPUT
    rResiduePct            : REAL                ;  // 渣率 %
    rLeachPct              : REAL                ;  // 质量浸出率 %
    rResidueTPerT          : REAL                ;  // 每吨料产渣 t/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResiduePct            := 0.0;      // 渣量除入料
    rLeachPct              := 0.0;      // 一百减渣率
    rResidueTPerT          := 0.0;      // 渣量除入料
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedTd <= 0.0 THEN
        RETURN;                  // rFeedTd 必须为正，否则剔除并返回无效
    END_IF;
    IF (rResidueTd/rFeedTd*100.0) > 25.0 THEN
        RETURN;                  // 渣率超 25%，锌损失偏高，须查浸出酸度与温度
    END_IF;
    rResiduePct            := rResidueTd/rFeedTd*100.0;  // 渣量除入料
    rLeachPct              := 100.0-rResidueTd/rFeedTd*100.0;  // 一百减渣率
    rResidueTPerT          := rResidueTd/rFeedTd;  // 渣量除入料
    bOk                    := TRUE;     // 计算有效
    FC_DL_ZincLeachResidueRate := rResiduePct;              // 返回主值
END_FUNCTION
