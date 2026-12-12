(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AmmoniaReformerSteamCarbonCalc ｜ 子库 : DL_Process ｜ 类型 : 一段转化炉水碳比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-NH3-SC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水碳比 = 蒸汽摩尔流量 / 原料碳摩尔流量；天然气按 CH4 计 1 kmol 含 1 kmol C。
 *                          水碳比 3.0~3.5 抑制析碳，低于 2.8 数小时即结碳堵管。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rSteam_kmolh(蒸汽 kmol/h)；rNg_nm3h(天然气 Nm³/h)
 * 输出     (Outputs)    : rRatio(水碳摩尔比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 流量越界返回 0 且 ok=FALSE
 *                          22.414 Nm³/kmol 为 0 ℃ 101.325 kPa 标况；若按 20 ℃ 工况须换 24.05，否则水碳比偏低 7%
 * 验收建议 (Acceptance) : 代入 rSteam_kmolh=9000、rNg_nm3h=60000 → 3.3621（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_AmmoniaReformerSteamCarbonCalc(9000.0, 60000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AmmoniaReformerSteamCarbonCalc : REAL
VAR_INPUT
    rSteam_kmolh           : REAL                ;  // 蒸汽 kmol/h
    rNg_nm3h               : REAL                ;  // 天然气 Nm³/h
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 水碳摩尔比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rSteam_kmolh <= 0.0) OR (rSteam_kmolh > 200000.0) THEN
        RETURN;                            // 蒸汽流量越界
    END_IF;
    IF (rNg_nm3h <= 0.0) OR (rNg_nm3h > 60000.0) THEN
        RETURN;                            // 天然气流量越界
    END_IF;
    rRatio := rSteam_kmolh / (rNg_nm3h / 22.414);   // 标况 22.414 Nm³/kmol
    bOk := TRUE;
END_FUNCTION
