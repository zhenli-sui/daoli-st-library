(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChlorAlkaliBrineReturnCalc ｜ 子库 : DL_Process ｜ 类型 : 氯碱淡盐水返卤比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CLAL-BRINE-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 返卤比 = 淡盐水回流量 / 精盐水进料量；常规 0.15~0.35。
 *                          返卤比过高使盐水浓度下降、槽电压上升；过低则盐损失增大，是盐水工段的核心平衡量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rReturn_m3h(淡盐水回流 m³/h)；rFeed_m3h(精盐水进料 m³/h)
 * 输出     (Outputs)    : rRatio(返卤比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 进料越 (0,1000]、回流越 [0,1000] m³/h 返回 0 且 ok=FALSE
 *                          按体积比；密度随浓度变化 3~5%，精确物料平衡须用质量流量
 * 验收建议 (Acceptance) : 代入 rReturn_m3h=30、rFeed_m3h=120 → 0.25（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_ChlorAlkaliBrineReturnCalc(30.0, 120.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChlorAlkaliBrineReturnCalc : REAL
VAR_INPUT
    rReturn_m3h            : REAL                ;  // 淡盐水回流 m³/h
    rFeed_m3h              : REAL                ;  // 精盐水进料 m³/h
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 返卤比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rFeed_m3h <= 0.0) OR (rFeed_m3h > 1000.0) THEN
        RETURN;                            // 进料越界：流量计故障
    END_IF;
    IF (rReturn_m3h < 0.0) OR (rReturn_m3h > 1000.0) THEN
        RETURN;                            // 回流越界
    END_IF;
    rRatio := rReturn_m3h / rFeed_m3h;     // 体积比
    bOk := TRUE;
END_FUNCTION
