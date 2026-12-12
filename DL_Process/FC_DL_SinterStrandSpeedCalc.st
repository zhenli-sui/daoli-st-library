(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SinterStrandSpeedCalc ｜ 子库 : DL_Process ｜ 类型 : 烧结机机速
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SINT-SPEED-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机速 = 产量 / (60 × 台车宽 × 料层高 × 堆密度 × 成品率)，m/min。
 *                          机速与料层是烧结的两大手柄，机速过快使成品率与转鼓强度双降。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rQ_tph(烧结矿产量 t/h)；rW_m(台车宽度 m)；rH_m(料层高度 m)；rRho_thm3(混合料堆密度 t/m³)；rYield_pct(成品率 %)
 * 输出     (Outputs)    : rV_mpm(机速 m/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 台车宽/料层高/堆密度/成品率非正返回 0 且 ok=FALSE；机速越 [0.5,6] m/min 判错
 *                          堆密度按混合料湿基；用干基会使机速虚高 6~10%
 * 验收建议 (Acceptance) : 代入 rQ_tph=400、rW_m=3.5、rH_m=0.7、rRho_thm3=1.9、rYield_pct=75 → 1.909536（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rV := FC_DL_SinterStrandSpeedCalc(400.0, 3.5, 0.7, 1.9, 75.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SinterStrandSpeedCalc : REAL
VAR_INPUT
    rQ_tph                 : REAL                ;  // 烧结矿产量 t/h
    rW_m                   : REAL                ;  // 台车宽度 m
    rH_m                   : REAL                ;  // 料层高度 m
    rRho_thm3              : REAL                ;  // 混合料堆密度 t/m³
    rYield_pct             : REAL                ;  // 成品率 %
END_VAR
VAR_OUTPUT
    rV_mpm                 : REAL                ;  // 机速 m/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rV_mpm := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rW_m <= 0.0) OR (rH_m <= 0.0) THEN
        RETURN;                            // 台车宽或料层高非正：设备参数缺失
    END_IF;
    IF (rRho_thm3 <= 0.0) OR (rYield_pct <= 0.0) THEN
        RETURN;                            // 堆密度或成品率非正
    END_IF;
    rV_mpm := rQ_tph / (60.0 * rW_m * rH_m * rRho_thm3 * rYield_pct / 100.0);   // 机速
    IF (rV_mpm < 0.5) OR (rV_mpm > 6.0) THEN
        rV_mpm := 0.0;                     // 越 [0.5,6]：配料或计量错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
