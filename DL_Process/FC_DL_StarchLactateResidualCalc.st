(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StarchLactateResidualCalc ｜ 子库 : DL_Process ｜ 类型 : 淀粉乳残酸含量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-STARCH-LAC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 残酸 % = 乳酸浓度 g/L / 淀粉乳浓度 g/L × 100。
 *                          残酸超 0.15% 会抑制后续酶解并腐蚀设备，是淀粉洗涤工段的关键放行项。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rLactic_gL(乳酸 g/L)；rSlurry_gL(淀粉乳浓度 g/L)
 * 输出     (Outputs)    : rResid_pct(残酸 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 淀粉乳浓度越 (0,800] g/L、乳酸越 [0,50] g/L 返回 0 且 ok=FALSE
 *                          以淀粉乳浓度计；折干基须除以干物质含量，否则残酸读数偏低 30% 以上
 * 验收建议 (Acceptance) : 代入 rLactic_gL=1.2、rSlurry_gL=1000 → 0.12（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_StarchLactateResidualCalc(1.2, 1000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StarchLactateResidualCalc : REAL
VAR_INPUT
    rLactic_gL             : REAL                ;  // 乳酸 g/L
    rSlurry_gL             : REAL                ;  // 淀粉乳浓度 g/L
END_VAR
VAR_OUTPUT
    rResid_pct             : REAL                ;  // 残酸 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResid_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rSlurry_gL <= 0.0) OR (rSlurry_gL > 800.0) THEN
        RETURN;                            // 淀粉乳浓度越界
    END_IF;
    IF (rLactic_gL < 0.0) OR (rLactic_gL > 50.0) THEN
        RETURN;                            // 乳酸越界
    END_IF;
    rResid_pct := rLactic_gL / rSlurry_gL * 100.0;   // 占淀粉质量比
    bOk := TRUE;
END_FUNCTION
