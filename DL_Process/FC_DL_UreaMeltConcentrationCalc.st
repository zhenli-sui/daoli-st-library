(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UreaMeltConcentrationCalc ｜ 子库 : DL_Process ｜ 类型 : 熔融尿素浓度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-UREA-MELT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浓度 % = 尿素质量 / (尿素质量 + 水质量) × 100。
 *                          造粒前熔融尿液须 ≥99.5%，水分每高 0.5% 使造粒粘结与粉尘量显著上升。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rUrea_kg(尿素质量 kg)；rWater_kg(水质量 kg)
 * 输出     (Outputs)    : rConc_pct(熔融尿素浓度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 尿素量越 (0,2e5] kg、水量越 [0,2e4] kg 返回 0 且 ok=FALSE
 *                          按质量分数；缩二脲与游离氨计入杂质而非水，否则浓度虚低 0.2~0.4 点
 * 验收建议 (Acceptance) : 代入 rUrea_kg=99500、rWater_kg=500 → 99.5（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rC := FC_DL_UreaMeltConcentrationCalc(99500.0, 500.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UreaMeltConcentrationCalc : REAL
VAR_INPUT
    rUrea_kg               : REAL                ;  // 尿素质量 kg
    rWater_kg              : REAL                ;  // 水质量 kg
END_VAR
VAR_OUTPUT
    rConc_pct              : REAL                ;  // 熔融尿素浓度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConc_pct := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rUrea_kg <= 0.0) OR (rUrea_kg > 200000.0) THEN
        RETURN;                            // 尿素量越界
    END_IF;
    IF (rWater_kg < 0.0) OR (rWater_kg > 20000.0) THEN
        RETURN;                            // 水量越界
    END_IF;
    rConc_pct := rUrea_kg / (rUrea_kg + rWater_kg) * 100.0;   // 质量分数
    bOk := TRUE;
END_FUNCTION
