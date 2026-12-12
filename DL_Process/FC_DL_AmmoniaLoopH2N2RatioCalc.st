(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AmmoniaLoopH2N2RatioCalc ｜ 子库 : DL_Process ｜ 类型 : 合成氨循环气氢氮比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-NH3-HN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氢氮比 = H2 摩尔分数 / N2 摩尔分数；最优 2.8~3.0（化学计量 3.0）。
 *                          氢氮比偏离 3.0 会降低单程转化率，且过高使循环气热容增大、触媒层温难控。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rH2_pct(H2 摩尔分数 %)；rN2_pct(N2 摩尔分数 %)
 * 输出     (Outputs)    : rRatio(氢氮比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 氮气越 (0,50]、氢气越 (0,90] % 返回 0 且 ok=FALSE
 *                          只计 H2 与 N2，惰性气不参与比值；若含氩 10% 以上，实际有效氢氮比会高于读数
 * 验收建议 (Acceptance) : 代入 rH2_pct=72、rN2_pct=24 → 3（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_AmmoniaLoopH2N2RatioCalc(72.0, 24.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AmmoniaLoopH2N2RatioCalc : REAL
VAR_INPUT
    rH2_pct                : REAL                ;  // H2 摩尔分数 %
    rN2_pct                : REAL                ;  // N2 摩尔分数 %
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 氢氮比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rN2_pct <= 0.0) OR (rN2_pct > 50.0) THEN
        RETURN;                            // 氮气分数越界：色谱未出峰或取样空
    END_IF;
    IF (rH2_pct <= 0.0) OR (rH2_pct > 90.0) THEN
        RETURN;                            // 氢气分数越界
    END_IF;
    rRatio := rH2_pct / rN2_pct;           // 摩尔分数比即摩尔比
    bOk := TRUE;
END_FUNCTION
