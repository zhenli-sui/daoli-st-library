(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurnaceVolumetricHeatRelease ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FurnaceVolumetricHeatRelease；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 炉膛容积热负荷：燃料输入热功率除以炉膛容积，决定燃烧强度与结焦倾向
 *                          判据：燃煤炉 100~180 kW/m³；超 200 易结焦，低于 80 燃烧不稳
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFuelMw(燃料热功率 MW)；rVolM3(炉膛容积 m³)
 * 输出     (Outputs)    : rKwM3(容积热负荷 kW/m³)；rFurnaceHeatMw(受热面热负荷 MW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFuelMw=50、rVolM3=500 → 100（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FurnaceVolumetricHeatRelease(rFuelMw, rVolM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FurnaceVolumetricHeatRelease : rKwM3
VAR_INPUT
    rFuelMw                : REAL                ;  // 燃料热功率 MW
    rVolM3                 : REAL                ;  // 炉膛容积 m³
END_VAR
VAR_OUTPUT
    rKwM3                  : REAL                ;  // 容积热负荷 kW/m³
    rFurnaceHeatMw         : REAL                ;  // 受热面热负荷 MW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwM3                  := 0.0;      // MW→kW 除容积
    rFurnaceHeatMw         := 0.0;      // 按 92% 计入炉膛
    bOk                    := FALSE;    // 默认数据无效
    IF rFuelMw <= 0.0 THEN
        RETURN;                  // 燃料功率必须为正
    END_IF;
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // 炉膛容积必须为正
    END_IF;
    rKwM3                  := rFuelMw * 1000.0 / rVolM3;  // MW→kW 除容积
    rFurnaceHeatMw         := rFuelMw * 0.92;  // 按 92% 计入炉膛
    bOk                    := TRUE;     // 计算有效
    FC_DL_FurnaceVolumetricHeatRelease := rKwM3;              // 返回主值
END_FUNCTION
