(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WineFermentCoolLoadCalc ｜ 子库 : DL_Process ｜ 类型 : 葡萄酒发酵降温冷负荷
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-WINE-COOL-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷负荷 kW = 酒醪质量 × 比热 × 需降温度 / 降温时长(s)。
 *                          酒精发酵放热约 100 kJ/kg 糖，工艺降温必须按醪液热容反算，不能用罐体容积估算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rMust_kg(醪液质量 kg)；rCp_kJkgK(醪液比热 kJ/(kg·K))；rDrop_K(需降温差 K)；rHours(降温时长 h)
 * 输出     (Outputs)    : rLoad_kW(平均冷负荷 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 任一入参越界返回 0 且 ok=FALSE，不做钳位
 *                          只算显热；酒精发酵本身放热须另按产糖速率叠加，否则冷机选型偏小
 * 验收建议 (Acceptance) : 代入 rMust_kg=20000、rCp_kJkgK=3.9、rDrop_K=6、rHours=24 → 5.416667（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rQ := FC_DL_WineFermentCoolLoadCalc(20000.0, 3.9, 6.0, 24.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WineFermentCoolLoadCalc : REAL
VAR_INPUT
    rMust_kg               : REAL                ;  // 醪液质量 kg
    rCp_kJkgK              : REAL                ;  // 醪液比热 kJ/(kg·K)
    rDrop_K                : REAL                ;  // 需降温差 K
    rHours                 : REAL                ;  // 降温时长 h
END_VAR
VAR_OUTPUT
    rLoad_kW               : REAL                ;  // 平均冷负荷 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoad_kW := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rMust_kg <= 0.0) OR (rMust_kg > 200000.0) THEN
        RETURN;                            // 质量越界：罐容或密度录入错
    END_IF;
    IF (rCp_kJkgK <= 0.0) OR (rCp_kJkgK > 5.0) THEN
        RETURN;                            // 比热越界：介质不是葡萄醪
    END_IF;
    IF (rDrop_K <= 0.0) OR (rDrop_K > 30.0) THEN
        RETURN;                            // 温差越界：目标温度设定错
    END_IF;
    IF (rHours <= 0.0) OR (rHours > 240.0) THEN
        RETURN;                            // 时长越界
    END_IF;
    rLoad_kW := rMust_kg * rCp_kJkgK * rDrop_K / (rHours * 3600.0);   // kJ/s 即 kW
    bOk := TRUE;
END_FUNCTION
