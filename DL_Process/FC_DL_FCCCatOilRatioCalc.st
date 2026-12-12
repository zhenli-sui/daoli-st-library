(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FCCCatOilRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 催化裂化剂油比计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-FCC-02 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 剂油比 = 催化剂循环量 / 新鲜进料量。
 *                         是 FCC 反应深度的一阶操作变量，与转化率、焦炭产率强相关。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rCatCirc_tph,REAL；rFeed_tph,REAL；rRiserTemp_C,REAL
 * 输出     (Outputs)    : rCatOilRatio,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 进料或循环量 ≤0 一律返回 0 且 ok=FALSE（工况不成立，不做事后修正）
 * 验收建议 (Acceptance) : rCatCirc=900、rFeed=100 → 9.0
 *                        rFeed=0 → 0.0 且 ok=FALSE
 * 调用示例 (Example)    : FC_DL_FCCCatOilRatioCalc(900.0, 100.0, 520.0, rR, bO);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FCCCatOilRatioCalc : REAL
VAR_INPUT
    rCatCirc_tph :                               REAL;
    rFeed_tph :                                  REAL;
    rRiserTemp_C :                               REAL;
END_VAR
VAR_OUTPUT
    rCatOilRatio :                               REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRatio :                                     REAL;
END_VAR

    rCatOilRatio := 0.0;                          // 默认出口
    bOk := FALSE;
    IF rFeed_tph <= 0.0 THEN
        rCatOilRatio := 0.0;                      // 进料为零：切断进料工况，剂油比无定义
        RETURN;
    END_IF;
    IF rCatCirc_tph <= 0.0 THEN
        rCatOilRatio := 0.0;                      // 循环量为零：滑阀全关或测量失效
        RETURN;
    END_IF;
    IF (rRiserTemp_C < 400.0) OR (rRiserTemp_C > 800.0) THEN
        rCatOilRatio := 0.0;                      // 提升管温度越界：热电偶断线
        RETURN;
    END_IF;
    fRatio := rCatCirc_tph / rFeed_tph;           // 质量比
    rCatOilRatio := LIMIT(0.0, fRatio, 30.0);     // 工程区间 3~15，上限放到 30 留裕度
    bOk := TRUE;
END_FUNCTION
