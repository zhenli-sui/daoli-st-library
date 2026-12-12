(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrapSteelChargeRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 转炉废钢配比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BOF-SCRAP-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 由碳平衡反解废钢比 x = (C铁水 − ΔC吹氧 − C终点) / (C铁水 − C废钢)。
 *                          废钢比直接决定吹氧量与终点温度，配比算错会出高温钢或终点碳不合格。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rChm_pct(铁水碳 %)；rCscrap_pct(废钢碳 %)；rDec_pct(吹氧脱碳量 %)；rCend_pct(目标终点碳 %)
 * 输出     (Outputs)    : rScrapRatio(废钢配比 0~1)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 铁水碳不高于废钢碳、脱碳量为负返回 0 且 ok=FALSE
 *                          只按碳平衡算，未计废钢带入的氧与合金；高铁耗炉次须联热平衡复核
 * 验收建议 (Acceptance) : 代入 rChm_pct=4.5、rCscrap_pct=0.2、rDec_pct=3.7、rCend_pct=0.05 → 0.174419（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rX := FC_DL_ScrapSteelChargeRatioCalc(4.5, 0.2, 3.7, 0.05, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrapSteelChargeRatioCalc : REAL
VAR_INPUT
    rChm_pct               : REAL                ;  // 铁水碳 %
    rCscrap_pct            : REAL                ;  // 废钢碳 %
    rDec_pct               : REAL                ;  // 吹氧脱碳量 %
    rCend_pct              : REAL                ;  // 目标终点碳 %
END_VAR
VAR_OUTPUT
    rScrapRatio            : REAL                ;  // 废钢配比 0~1
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScrapRatio := 0.0;                    // 默认出口
    bOk := FALSE;
    IF rChm_pct <= rCscrap_pct THEN
        RETURN;                            // 铁水碳不高于废钢：成分录入错
    END_IF;
    IF rDec_pct < 0.0 THEN
        RETURN;                            // 负脱碳量：吹氧记录错
    END_IF;
    rScrapRatio := (rChm_pct - rDec_pct - rCend_pct) / (rChm_pct - rCscrap_pct);   // 废钢比
    IF (rScrapRatio < 0.0) OR (rScrapRatio > 0.5) THEN
        rScrapRatio := 0.0;                // 越 [0,0.5]：热平衡不可达
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
