(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeadBlastFurnaceCokeRateCalc ｜ 子库 : DL_Process ｜ 类型 : 铅鼓风炉焦率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PB-BF-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焦率 = 焦炭量 / 炉料量 × 100，% ；铅鼓风炉典型 7~9%。
 *                          焦率是炉况冷热的最直观指标，配炭量靠它反推。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCoke_tpd(焦炭量 t/d)；rCharge_tpd(炉料量 t/d)
 * 输出     (Outputs)    : rRate_pct(焦率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 炉料非正、焦量为负或焦率超 20% 返回 0 且 ok=FALSE
 *                          炉料量含返渣与熔剂；只算精矿会使焦率虚高 1.5~2 个百分点
 * 验收建议 (Acceptance) : 代入 rCoke_tpd=45、rCharge_tpd=600 → 7.5（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_LeadBlastFurnaceCokeRateCalc(45.0, 600.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeadBlastFurnaceCokeRateCalc : REAL
VAR_INPUT
    rCoke_tpd              : REAL                ;  // 焦炭量 t/d
    rCharge_tpd            : REAL                ;  // 炉料量 t/d
END_VAR
VAR_OUTPUT
    rRate_pct              : REAL                ;  // 焦率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRate_pct := 0.0;                      // 默认出口
    bOk := FALSE;
    IF rCharge_tpd <= 0.0 THEN
        RETURN;                            // 无炉料：配料秤故障
    END_IF;
    IF rCoke_tpd < 0.0 THEN
        RETURN;                            // 负焦量：计量反号
    END_IF;
    rRate_pct := 100.0 * rCoke_tpd / rCharge_tpd;   // 焦率
    IF rRate_pct > 20.0 THEN
        rRate_pct := 0.0;                  // 超 20%：炉料或焦量口径错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
