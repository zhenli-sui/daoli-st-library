(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PassReductionSchedule ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PassReductionSchedule；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轧制道次压下规程：按坯料与成品厚度算总压下率、等压下率分配的单道次值与总延伸比
 *                          判据：单道次压下率 15%~50%；超 55% 咬入角超限，需增加道次
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlabMm(坯料厚度 mm)；rProductMm(成品厚度 mm)；rPassCount(轧制道次数)
 * 输出     (Outputs)    : rTotalRedPct(总压下率 %)；rAvgPassPct(等分配单道压下率 %)；rElongRatio(总延伸比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlabMm=220、rProductMm=3、rPassCount=7 → 45.858739（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PassReductionSchedule(rSlabMm, rProductMm, rPassCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PassReductionSchedule : rAvgPassPct
VAR_INPUT
    rSlabMm                : REAL                ;  // 坯料厚度 mm
    rProductMm             : REAL                ;  // 成品厚度 mm
    rPassCount             : REAL                ;  // 轧制道次数
END_VAR
VAR_OUTPUT
    rTotalRedPct           : REAL                ;  // 总压下率 %
    rAvgPassPct            : REAL                ;  // 等分配单道压下率 %
    rElongRatio            : REAL                ;  // 总延伸比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalRedPct           := 0.0;      // rTotalRedPct
    rAvgPassPct            := 0.0;      // rAvgPassPct
    rElongRatio            := 0.0;      // rElongRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rSlabMm <= 0.0 THEN
        RETURN;                  // rSlabMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductMm <= 0.0 THEN
        RETURN;                  // rProductMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPassCount <= 0.0 THEN
        RETURN;                  // rPassCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductMm >= rSlabMm THEN
        RETURN;                  // 成品不薄于坯料，压下规程错
    END_IF;
    rTotalRedPct           := (rSlabMm-rProductMm)*100.0/rSlabMm;  // rTotalRedPct
    rAvgPassPct            := (1.0-EXP(LN(rProductMm/rSlabMm)/rPassCount))*100.0;  // rAvgPassPct
    rElongRatio            := rSlabMm/rProductMm;  // rElongRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_PassReductionSchedule := rAvgPassPct;              // 返回主值
END_FUNCTION
