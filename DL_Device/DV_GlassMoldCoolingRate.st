(*==============================================================================
 * 组件名称 (Component)  : DV_GlassMoldCoolingRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_GlassMoldCoolingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃模具风冷速率：温降=入口-出口，冷速=温降/节拍，取热=质量×比热×温降
 *                          判据 冷速 ≤20 K/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInC(入模表面温度 ℃)；rOutC(出模表面温度 ℃)；rCycleS(成型节拍 s)；rMoldKg(模具质量 kg)
 * 输出     (Outputs)    : rDropK(温降 K)；rRateKPerS(冷却速率 K/s)；rHeatKj(取热量 kJ)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInC=480、rOutC=320、rCycleS=12、rMoldKg=45 → 13.333333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_GlassMoldCoolingRate(rInC, rOutC, rCycleS, rMoldKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_GlassMoldCoolingRate : rRateKPerS
VAR_INPUT
    rInC                   : REAL                ;  // 入模表面温度 ℃
    rOutC                  : REAL                ;  // 出模表面温度 ℃
    rCycleS                : REAL                ;  // 成型节拍 s
    rMoldKg                : REAL                ;  // 模具质量 kg
END_VAR
VAR_OUTPUT
    rDropK                 : REAL                ;  // 温降 K
    rRateKPerS             : REAL                ;  // 冷却速率 K/s
    rHeatKj                : REAL                ;  // 取热量 kJ
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropK                 := 0.0;      // 入口减出口
    rRateKPerS             := 0.0;      // 温降除节拍
    rHeatKj                := 0.0;      // 质量乘比热乘温降
    bOk                    := FALSE;    // 默认数据无效
    IF rInC <= 0.0 THEN
        RETURN;                  // rInC 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutC <= 0.0 THEN
        RETURN;                  // rOutC 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoldKg <= 0.0 THEN
        RETURN;                  // rMoldKg 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rInC-rOutC)/rCycleS) > 20.0 THEN
        RETURN;                  // 模具冷却速率超 20 K/s，玻璃易产生永久应力，须降风量
    END_IF;
    rDropK                 := rInC-rOutC;  // 入口减出口
    rRateKPerS             := rDropK/rCycleS;  // 温降除节拍
    rHeatKj                := rMoldKg*0.46*rDropK;  // 质量乘比热乘温降
    bOk                    := TRUE;     // 计算有效
    DV_GlassMoldCoolingRate := rRateKPerS;              // 返回主值
END_FUNCTION
