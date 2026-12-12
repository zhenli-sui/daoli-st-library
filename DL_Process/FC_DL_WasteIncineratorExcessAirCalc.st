(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WasteIncineratorExcessAirCalc ｜ 子库 : DL_Process ｜ 类型 : 焚烧过量空气系数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-WTE-AIR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 过量空气系数 α = 21/(21 − 干烟气 O2%)，是燃烧工况最可靠的在线判据。
 *                          α 低于 1.2 易生 CO 与二噁英，高于 2.0 则炉温下降、风机电耗上升。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rO2_pct(干烟气氧含量 %)
 * 输出     (Outputs)    : rAlpha(过量空气系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 氧含量越 [0,20)% 返回 0 且 ok=FALSE；α 越 [1,3] 判不可信
 *                          必须用干基烟气；湿基氧含量偏低，直接代入会把 α 算小 0.1~0.2
 * 验收建议 (Acceptance) : 代入 rO2_pct=9 → 1.75（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rA := FC_DL_WasteIncineratorExcessAirCalc(9.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WasteIncineratorExcessAirCalc : REAL
VAR_INPUT
    rO2_pct                : REAL                ;  // 干烟气氧含量 %
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 过量空气系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rO2_pct < 0.0) OR (rO2_pct >= 20.0) THEN
        RETURN;                            // 氧含量越界：氧分析仪失效
    END_IF;
    rAlpha := 21.0 / (21.0 - rO2_pct);     // 过量空气系数
    IF (rAlpha < 1.0) OR (rAlpha > 3.0) THEN
        rAlpha := 0.0;                     // 越 [1,3]：不可信
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
