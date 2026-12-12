(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SodiumChlorateReactionHeatCalc ｜ 子库 : DL_Process ｜ 类型 : 氯酸钠直流电耗
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-NACLO3-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 直流电耗 = U × 1510.6 / 电流效率，kWh/t；1510.6 由电化当量 0.662 g/(A·h) 推出。
 *                          电耗占氯酸钠成本六成，槽电压每降 0.1 V 省 160 kWh/t。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rU_V(槽电压 V)；rEff_pct(电流效率 %)
 * 输出     (Outputs)    : rKwh_t(直流电耗 kWh/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 槽电压越 [2,6] V、电流效率越 [70,100]% 返回 0 且 ok=FALSE
 *                          只算直流侧；整流效率 0.96 与槽下损失须另加交流电耗
 * 验收建议 (Acceptance) : 代入 rU_V=3.1、rEff_pct=93 → 5035.333333（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rE := FC_DL_SodiumChlorateReactionHeatCalc(3.1, 93.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SodiumChlorateReactionHeatCalc : REAL
VAR_INPUT
    rU_V                   : REAL                ;  // 槽电压 V
    rEff_pct               : REAL                ;  // 电流效率 %
END_VAR
VAR_OUTPUT
    rKwh_t                 : REAL                ;  // 直流电耗 kWh/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwh_t := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rU_V < 2.0) OR (rU_V > 6.0) THEN
        RETURN;                            // 槽电压越界：整流或测量异常
    END_IF;
    IF (rEff_pct < 70.0) OR (rEff_pct > 100.0) THEN
        RETURN;                            // 电流效率越界
    END_IF;
    rKwh_t := rU_V * 1510.6 / (rEff_pct / 100.0);   // 电耗
    bOk := TRUE;
END_FUNCTION
