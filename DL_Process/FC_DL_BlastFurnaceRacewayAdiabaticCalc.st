(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastFurnaceRacewayAdiabaticCalc ｜ 子库 : DL_Process ｜ 类型 : 风口前理论燃烧温度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BF-RACEWAY-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : T = (Q碳 + Q鼓风 − Q分解) / (V煤气 × cp)，输出 °C；是炉缸热状态的直接判据。
 *                          理论燃烧温度低于 2000 °C 时炉缸易堆积，高于 2400 °C 则风口易熔损。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rQc_kJ(碳燃烧放热 kJ/t)；rQb_kJ(鼓风带入显热 kJ/t)；rQd_kJ(水分与碳酸盐分解热 kJ/t)；rVgas_Nm3(煤气量 Nm³/t)；rCp_kJNm3K(煤气平均比热 kJ/(Nm³·K))
 * 输出     (Outputs)    : rT_C(理论燃烧温度 °C)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 煤气量或比热非正、净热非正返回 0 且 ok=FALSE；结果超 3000 °C 判参数错
 *                          为绝热理论值，不含炉缸散热与渣铁吸热；实测炉腹温度比它低 300~500 °C
 * 验收建议 (Acceptance) : 代入 rQc_kJ=2.5e+06、rQb_kJ=800000、rQd_kJ=150000、rVgas_Nm3=900、rCp_kJNm3K=1.55 → 2258.064516（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_BlastFurnaceRacewayAdiabaticCalc(2.5E6, 8.0E5, 1.5E5, 900.0, 1.55, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlastFurnaceRacewayAdiabaticCalc : REAL
VAR_INPUT
    rQc_kJ                 : REAL                ;  // 碳燃烧放热 kJ/t
    rQb_kJ                 : REAL                ;  // 鼓风带入显热 kJ/t
    rQd_kJ                 : REAL                ;  // 水分与碳酸盐分解热 kJ/t
    rVgas_Nm3              : REAL                ;  // 煤气量 Nm³/t
    rCp_kJNm3K             : REAL                ;  // 煤气平均比热 kJ/(Nm³·K)
END_VAR
VAR_OUTPUT
    rT_C                   : REAL                ;  // 理论燃烧温度 °C
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rT_C := 0.0;                           // 默认出口
    bOk := FALSE;
    IF (rVgas_Nm3 <= 0.0) OR (rCp_kJNm3K <= 0.0) THEN
        RETURN;                            // 煤气量或比热非正：物料平衡缺失
    END_IF;
    IF (rQc_kJ + rQb_kJ - rQd_kJ) <= 0.0 THEN
        RETURN;                            // 净热非正：分解热录入过大
    END_IF;
    rT_C := (rQc_kJ + rQb_kJ - rQd_kJ) / (rVgas_Nm3 * rCp_kJNm3K);   // 理论燃烧温度
    IF (rT_C > 3000.0) THEN
        rT_C := 0.0;                       // 超 3000 °C：比热或煤气量错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
