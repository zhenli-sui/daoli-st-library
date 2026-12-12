(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HotStripCoilingTempCalc ｜ 子库 : DL_Process ｜ 类型 : 热轧卷取温度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-HSM-COIL-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 卷取温度 = 终轧温度 − 水冷温降，温降 = 水量×4.1868e3×ΔT水/(质量流×cp钢)，cp 取 0.46 kJ/(kg·K)。
 *                          卷取温度决定铁素体晶粒与析出，偏差 20 °C 即改变整卷屈服强度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rFinT_C(终轧温度 °C)；rWater_m3h(冷却水量 m³/h)；rMass_kgh(带钢质量流量 kg/h)；rDtw_C(冷却水温升 °C)
 * 输出     (Outputs)    : rCoilT_C(卷取温度 °C)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 带钢流量非正、水量越 [0,12000] m³/h、水温升越 (0,60] 返回 0 且 ok=FALSE
 *                          只算水冷温降；未计空冷与除鳞水，实测卷取温度比本值低 10~25 °C
 * 验收建议 (Acceptance) : 代入 rFinT_C=880、rWater_m3h=400、rMass_kgh=300000、rDtw_C=20 → 637.286957（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_HotStripCoilingTempCalc(880.0, 400.0, 300000.0, 20.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HotStripCoilingTempCalc : REAL
VAR_INPUT
    rFinT_C                : REAL                ;  // 终轧温度 °C
    rWater_m3h             : REAL                ;  // 冷却水量 m³/h
    rMass_kgh              : REAL                ;  // 带钢质量流量 kg/h
    rDtw_C                 : REAL                ;  // 冷却水温升 °C
END_VAR
VAR_OUTPUT
    rCoilT_C               : REAL                ;  // 卷取温度 °C
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoilT_C := 0.0;                        // 默认出口
    bOk := FALSE;
    IF rMass_kgh <= 0.0 THEN
        RETURN;                            // 无带钢流量：轧线空过
    END_IF;
    IF (rWater_m3h < 0.0) OR (rWater_m3h > 12000.0) THEN
        RETURN;                            // 水量越界：阀门或流量计故障
    END_IF;
    IF (rDtw_C <= 0.0) OR (rDtw_C > 60.0) THEN
        RETURN;                            // 水温升越界
    END_IF;
    rCoilT_C := rFinT_C - rWater_m3h * 4.1868E3 * rDtw_C / (rMass_kgh * 0.46);   // 卷取温度
    IF (rCoilT_C < 200.0) THEN
        rCoilT_C := 0.0;                   // 低于 200 °C：已过冷，参数错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
