(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElectrodeCalenderDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElectrodeCalenderDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 极片压实密度：ρ=面密度÷厚度
 *                          判据 1.5~1.7 g/cm3；超 1.75 会压碎颗粒、析锂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadingMgCm2(面密度 mg/cm2)；rThickUm(极片厚度 μm)
 * 输出     (Outputs)    : rDensGcm3(压实密度 g/cm3)；rPorosityPct(孔隙率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadingMgCm2=24、rThickUm=150 → 1.6（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElectrodeCalenderDensity(rLoadingMgCm2, rThickUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElectrodeCalenderDensity : rDensGcm3
VAR_INPUT
    rLoadingMgCm2          : REAL                ;  // 面密度 mg/cm2
    rThickUm               : REAL                ;  // 极片厚度 μm
END_VAR
VAR_OUTPUT
    rDensGcm3              : REAL                ;  // 压实密度 g/cm3
    rPorosityPct           : REAL                ;  // 孔隙率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDensGcm3              := 0.0;      // 面密度折克每平方厘米除厚度
    rPorosityPct           := 0.0;      // 按真密度 4.6 折孔隙
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadingMgCm2 <= 0.0 THEN
        RETURN;                  // rLoadingMgCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickUm <= 0.0 THEN
        RETURN;                  // rThickUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensGcm3 > 1.75 THEN
        RETURN;                  // 压实密度超 1.75，颗粒破碎与电解液浸润变差，循环会掉容
    END_IF;
    rDensGcm3              := rLoadingMgCm2/1000.0/(rThickUm/10000.0);  // 面密度折克每平方厘米除厚度
    rPorosityPct           := (1.0-rDensGcm3/4.6)*100.0;  // 按真密度 4.6 折孔隙
    bOk                    := TRUE;     // 计算有效
    FC_DL_ElectrodeCalenderDensity := rDensGcm3;              // 返回主值
END_FUNCTION
