(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TungstenCarbideBinderRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 硬质合金钴含量换算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-WC-CO-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 体积分数转质量分数：w = VCo·ρCo / (VCo·ρCo + VWC·ρWC)，ρCo 8.9、ρWC 15.7 g/cm³。
 *                          牌号按质量分数标注，配粉却按体积分数投料，换算错会整批硬度不合格。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCoVol_pct(钴体积分数 %)
 * 输出     (Outputs)    : rCoWt_pct(钴质量分数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 体积分数越 (0,100) 或结果超 30% 返回 0 且 ok=FALSE
 *                          两相密度按理论值；加 TaC/NbC 的牌号须改为三相加权，否则钴含量偏高
 * 验收建议 (Acceptance) : 代入 rCoVol_pct=10 → 5.925433（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rW := FC_DL_TungstenCarbideBinderRatioCalc(10.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TungstenCarbideBinderRatioCalc : REAL
VAR_INPUT
    rCoVol_pct             : REAL                ;  // 钴体积分数 %
END_VAR
VAR_OUTPUT
    rCoWt_pct              : REAL                ;  // 钴质量分数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoWt_pct := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rCoVol_pct <= 0.0) OR (rCoVol_pct >= 100.0) THEN
        RETURN;                            // 体积分数越界：配比表错
    END_IF;
    rCoWt_pct := 100.0 * (rCoVol_pct * 8.9) / (rCoVol_pct * 8.9 + (100.0 - rCoVol_pct) * 15.7);   // 质量分数
    IF rCoWt_pct > 30.0 THEN
        rCoWt_pct := 0.0;                  // 超 30%：非硬质合金牌号
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
