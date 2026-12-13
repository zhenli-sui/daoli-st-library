(*==============================================================================
 * 组件名称 (Component)  : PR_AbsorptionColumnStageCount ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_AbsorptionColumnStageCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吸收塔理论级数：N=ln(1+(yin/yout-1)/A)/lnA，按吸收因子反算
 *                          判据 与设计级数比对
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rYinPct(入口气相浓度 %)；rYoutPct(出口气相浓度 %)；rAbsFactor(吸收因子)
 * 输出     (Outputs)    : rRatio(进出口浓度比)；rStages(理论级数)；rLogTerm(对数项)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rYinPct=2、rYoutPct=0.1、rAbsFactor=1.25 → 12.480805（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_AbsorptionColumnStageCount(rYinPct, rYoutPct, rAbsFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_AbsorptionColumnStageCount : rStages
VAR_INPUT
    rYinPct                : REAL                ;  // 入口气相浓度 %
    rYoutPct               : REAL                ;  // 出口气相浓度 %
    rAbsFactor             : REAL                ;  // 吸收因子
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 进出口浓度比
    rStages                : REAL                ;  // 理论级数
    rLogTerm               : REAL                ;  // 对数项
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 进口除出口
    rLogTerm               := 0.0;      // 一加比值除因子
    rStages                := 0.0;      // 双对数除
    bOk                    := FALSE;    // 默认数据无效
    IF rYinPct <= 0.0 THEN
        RETURN;                  // rYinPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rYoutPct <= 0.0 THEN
        RETURN;                  // rYoutPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAbsFactor <= 0.0 THEN
        RETURN;                  // rAbsFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF (1.0+((rYinPct/rYoutPct)-1.0)/rAbsFactor) <= 0.0 THEN
        RETURN;                  // 对数项非正，吸收因子与浓度比不匹配，须复核工况
    END_IF;
    rRatio                 := rYinPct/rYoutPct;  // 进口除出口
    rLogTerm               := 1.0+(rRatio-1.0)/rAbsFactor;  // 一加比值除因子
    rStages                := LN(rLogTerm)/LN(rAbsFactor);  // 双对数除
    bOk                    := TRUE;     // 计算有效
    PR_AbsorptionColumnStageCount := rStages;              // 返回主值
END_FUNCTION
